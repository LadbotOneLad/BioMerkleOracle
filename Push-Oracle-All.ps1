#Requires -Version 5.1
$ErrorActionPreference = "Stop"

$Root       = "C:\Users\xyoai\BioMerkleOracle"
Set-Location $Root

$Utf8NoBom  = New-Object System.Text.UTF8Encoding($false)
$RootDoc    = Join-Path $Root "oracle_data\karen_merkle_root.json"
$LedgerPath = Join-Path $Root "oracle_data\oracle_ledger.jsonl"

if (-not (Test-Path $RootDoc)) {
    throw "Missing $RootDoc - run Seal-And-RootHash-Karen.ps1 first."
}

$rootObj    = Get-Content $RootDoc -Raw | ConvertFrom-Json
$merkleRoot = [string]$rootObj.merkle_root
$fileCount  = [int]$rootObj.file_count

# 1. Local IPFS (Kubo) pin for the Merkle manifest
$ipfsCid = $null
if (Get-Command ipfs -ErrorAction SilentlyContinue) {
    try {
        $cidOut = (& ipfs add -Q --pin=true $RootDoc 2>$null)
        if ($LASTEXITCODE -eq 0 -and $cidOut) {
            $ipfsCid = ($cidOut | Select-Object -Last 1).Trim()
        }
    } catch {
        Write-Host "[WARN] IPFS pin failed: $($_.Exception.Message)" -ForegroundColor Yellow
    }
} else {
    Write-Host "[WARN] 'ipfs' not in PATH - skipping local Kubo pin." -ForegroundColor Yellow
}

# 2. Git commit + push (if remote exists)
git add -A
$statusShort = git status --porcelain
if ($statusShort) {
    git commit -m "seal: BioMerkleOracle root $merkleRoot ($fileCount files)"
}

$gitHead = (git rev-parse HEAD).Trim()
$branch  = (git rev-parse --abbrev-ref HEAD).Trim()
$remotes = @(git remote)
$pushed  = $false

if ($remotes.Count -gt 0) {
    git push $remotes[0] $branch
    $pushed = $true
} else {
    Write-Host "[WARN] No git remote configured." -ForegroundColor Yellow
}

# 3. Optional real EVM / Hardhat anchor (requires ORACLE_RPC_URL + ORACLE_ANCHOR_CMD)
$chainAnchor = $null
if ($env:ORACLE_RPC_URL -and $env:ORACLE_ANCHOR_CMD) {
    $env:ORACLE_MERKLE_ROOT = $merkleRoot
    $env:ORACLE_GIT_HEAD    = $gitHead
    $env:ORACLE_IPFS_CID    = $ipfsCid
    $anchorOut = Invoke-Expression $env:ORACLE_ANCHOR_CMD
    $chainAnchor = @{
        rpc_url = $env:ORACLE_RPC_URL
        output  = ($anchorOut | Out-String).Trim()
    }
} else {
    Write-Host "[WARN] Set ORACLE_RPC_URL and ORACLE_ANCHOR_CMD to anchor on-chain." -ForegroundColor Yellow
}

# 4. Append immutable local ledger line + seal sidecar
$entry = [ordered]@{
    ts_utc       = (Get-Date).ToUniversalTime().ToString("o")
    git_head     = $gitHead
    git_pushed   = $pushed
    ipfs_cid     = $ipfsCid
    merkle_root  = $merkleRoot
    file_count   = $fileCount
    chain_anchor = $chainAnchor
}

$line = ($entry | ConvertTo-Json -Compress) + "`n"
[System.IO.File]::AppendAllText($LedgerPath, $line, $Utf8NoBom)

$ledgerHash = (Get-FileHash -Path $LedgerPath -Algorithm SHA256).Hash.ToLowerInvariant()
[System.IO.File]::WriteAllText("$LedgerPath.sha256", "$ledgerHash  oracle_ledger.jsonl`n", $Utf8NoBom)

[PSCustomObject]@{
    GitHead    = $gitHead
    GitPushed  = $pushed
    IpfsCid    = $ipfsCid
    MerkleRoot = $merkleRoot
    Anchored   = ($null -ne $chainAnchor)
    LedgerSha  = $ledgerHash.Substring(0, 16)
}