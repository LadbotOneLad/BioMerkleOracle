#Requires -Version 5.1
<#
.SYNOPSIS
    aiagency101.xyo — SOVEREIGN HEX-7 & MERKLE CORE ENGINE
.COPYRIGHT
    Copyright (c) 2026 Robert Doe (aiagency101.xyo | robdoe.com | aiagency101.pw | robertdoe.pw | NSW, Australia). All Rights Reserved.
.LICENSE
    PROPRIETARY & CONFIDENTIAL — ALL RIGHTS RESERVED
    No permission is granted to copy, modify, redistribute, or use this software
    commercially without prior written authorization from the Copyright Holder.
    Governed by the laws of New South Wales, Commonwealth of Australia.
#>
param(
    [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
    [string]$Owner    = "LadbotOneLad",
    [string]$RepoName = "BioMerkleOracle"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-Sha256Hex {
    param([string]$InputText)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($InputText)
        return ([System.BitConverter]::ToString($sha.ComputeHash($bytes)) -replace "-", "").ToLowerInvariant()
    }
    finally { $sha.Dispose() }
}

function Get-MerkleRoot {
    param([string[]]$Leaves)
    if ($Leaves.Count -eq 0) { return (Get-Sha256Hex "") }
    $layer = New-Object System.Collections.Generic.List[string]
    foreach ($leaf in $Leaves) { $layer.Add((Get-Sha256Hex $leaf)) }
    while ($layer.Count -gt 1) {
        $nextLayer = New-Object System.Collections.Generic.List[string]
        for ($i = 0; $i -lt $layer.Count; $i += 2) {
            $left = $layer[$i]
            $right = if (($i + 1) -lt $layer.Count) { $layer[$i + 1] } else { $left }
            $nextLayer.Add((Get-Sha256Hex ($left + $right)))
        }
        $layer = $nextLayer
    }
    return $layer[0]
}

Set-Location $RepoPath
[Environment]::CurrentDirectory = $RepoPath
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# 1. Ensure clean git history above origin/main with zero leaked tokens
git reset --soft origin/main 2>$null
if (Test-Path (Join-Path $RepoPath "licenses_baked\absorbed")) {
    git rm -rf --cached "licenses_baked/absorbed" 2>$null
    Remove-Item -Path (Join-Path $RepoPath "licenses_baked\absorbed") -Recurse -Force
}

Get-ChildItem -Path $RepoPath -File -Recurse | Where-Object { $_.FullName -notmatch '\\\.git\\' -and $_.Extension -in @('.json','.md','.txt','.ps1','.py') } | ForEach-Object {
    $txt = [System.IO.File]::ReadAllText($_.FullName)
    $clean = $txt -replace 'gsk_[A-Za-z0-9]{20,}', 'REDACTED_GROQ_KEY' -replace 'sk-[A-Za-z0-9_-]{20,}', 'REDACTED_OPENAI_KEY'
    if ($txt -ne $clean) {
        [System.IO.File]::WriteAllText($_.FullName, $clean, $Utf8NoBom)
    }
}

# 2. Collect All Sovereign Witness Artifacts & Solidity Contracts in Canonical ASCII Order
$TargetFiles = @(
    Get-ChildItem -Path $RepoPath -File -Recurse |
    Where-Object {
        $_.FullName -notmatch '\\\.git\\' -and
        $_.Name -ne "MASTER_MERKLE_DAG_ROOTHASH.json"
    } |
    Sort-Object { $_.FullName.Substring($RepoPath.Length).TrimStart('\') -replace '\\', '/' }
)

$DagLeaves = New-Object System.Collections.Generic.List[string]
$ManifestEntries = New-Object System.Collections.Generic.List[object]

foreach ($f in $TargetFiles) {
    $relPath = $f.FullName.Substring($RepoPath.Length).TrimStart('\') -replace '\\', '/'
    $fileSha = (Get-FileHash -Path $f.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    $DagLeaves.Add("$relPath`:$fileSha")
    $ManifestEntries.Add([ordered]@{
        path       = $relPath
        sha256     = "0x$fileSha"
        size_bytes = $f.Length
    })
}

$MasterDagRoothash = "0x" + (Get-MerkleRoot -Leaves $DagLeaves.ToArray())

# 3. Export MASTER_MERKLE_DAG_ROOTHASH.json
$MasterJsonPath = Join-Path $RepoPath "MASTER_MERKLE_DAG_ROOTHASH.json"
$MasterArtifact = [ordered]@{
    protocol               = "BioMerkleOracle-Master-Merkle-DAG-v2.0"
    timestamp_utc          = (Get-Date).ToUniversalTime().ToString("o")
    location_anchor        = "City of Parramatta Council, Sydney NSW (AEDT UTC+11)"
    repository             = "$Owner/$RepoName"
    total_sealed_artifacts = $ManifestEntries.Count
    master_merkle_roothash = $MasterDagRoothash
    artifacts              = $ManifestEntries.ToArray()
}
[System.IO.File]::WriteAllText($MasterJsonPath, (($MasterArtifact | ConvertTo-Json -Depth 5) -replace "`r`n", "`n"), $Utf8NoBom)

# 4. Stage, Commit, Tag & Push to GitHub Merkle DAG
git add -A
git commit -m "seal(master-dag): canonical roothash [$($MasterDagRoothash.Substring(0, 14))]" `
           -m "Master-Merkle-DAG-Roothash: $MasterDagRoothash"

$CommitOid = (git rev-parse HEAD).Trim()
$TreeOid   = (git rev-parse "HEAD^{tree}").Trim()

git tag -f -a "v2.0.0-sovereign-master" -m "Master Merkle DAG Roothash: $MasterDagRoothash"
git push -u origin main --tags --force

Write-Host "+================================================================================+" -ForegroundColor DarkCyan
Write-Host "|  MASTER MERKLE DAG ROOTHASH SEALED & PUSHED :: $Owner/$RepoName       |" -ForegroundColor Cyan
Write-Host "+================================================================================+" -ForegroundColor DarkCyan
Write-Host ("| Sealed Artifacts       : {0,-53} |" -f "$($ManifestEntries.Count) files") -ForegroundColor Gray
Write-Host ("| Git Merkle Tree OID    : {0,-53} |" -f $TreeOid) -ForegroundColor Cyan
Write-Host ("| Git Merkle Commit OID  : {0,-53} |" -f $CommitOid) -ForegroundColor Yellow
Write-Host ("| Git Release Tag        : v2.0.0-sovereign-master                               |" ) -ForegroundColor Magenta
Write-Host ("| MASTER MERKLE ROOTHASH : {0} |" -f $MasterDagRoothash) -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor DarkCyan
