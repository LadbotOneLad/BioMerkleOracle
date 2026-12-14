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
    [string]$RepoDir = "C:\Users\xyoai\BioMerkleOracle",
    [string]$RpcUrl = "https://ethereum-rpc.publicnode.com",
    [string[]]$Addresses = @(
        "0x84CA4aFC3F395ebc0b519680B546Cd604C9c2018",
        "0xabf4e0A237E4632b1740fdBe118162aA33b4F5aD",
        "0x1AE2AF702063d304F8EBAC2153c91d79c62E381c"
    ),
    [string[]]$ScratchDirs = @(
        "_evm_live/",
        "_magnetic_proof/",
        "_orb_web/",
        "_sovereign_manifest/"
    ),
    [switch]$SyncOracleExcludes,
    [switch]$StageSnapshot
)

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Numerics

$Utf8NoBom = New-Object System.Text.UTF8Encoding -ArgumentList @($false)

function Write-LfFile {
    param([string]$Path, [string]$Content)
    $Normalized = ($Content -replace "`r`n", "`n") -replace "`r", "`n"
    if (-not $Normalized.EndsWith("`n")) { $Normalized += "`n" }
    [System.IO.File]::WriteAllText($Path, $Normalized, $Utf8NoBom)
}

function Get-FileSha256Upper {
    param([string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToUpperInvariant()
}

function Get-StringSha256Upper {
    param([string]$Text)
    $Sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $Bytes = $Utf8NoBom.GetBytes($Text)
        return ([System.BitConverter]::ToString($Sha.ComputeHash($Bytes)) -replace "-", "")
    }
    finally {
        $Sha.Dispose()
    }
}

function Resolve-CleanRpcUri {
    param([string]$RawUri)
    $Trimmed = $RawUri.Trim()
    if ($Trimmed -match "^\[([^\]]+)\]\((https?://[^\)]+)\)$") {
        $Trimmed = $Matches[2]
    }
    $Trimmed = $Trimmed.Trim("[", "]", "(", ")", '"', "'")
    $Uri = [System.Uri]$Trimmed
    if (-not ($Uri.Scheme -eq "https" -or $Uri.Scheme -eq "http")) {
        throw "Unsupported RPC URI scheme: '$Trimmed'"
    }
    return $Uri.AbsoluteUri
}

function Convert-HexToBigInt {
    param([string]$Hex)
    if ([string]::IsNullOrWhiteSpace($Hex) -or $Hex -eq "0x") {
        return [System.Numerics.BigInteger]::Zero
    }
    $Clean = ($Hex -replace "^0x", "").Trim()
    if ($Clean.Length % 2 -eq 1) { $Clean = "0" + $Clean }
    $BigHex = "00" + $Clean
    $ByteLen = [int]($BigHex.Length / 2)
    $Bytes = New-Object byte[] $ByteLen
    for ($i = 0; $i -lt $ByteLen; $i++) {
        $Bytes[$ByteLen - 1 - $i] = [Convert]::ToByte($BigHex.Substring($i * 2, 2), 16)
    }
    return New-Object System.Numerics.BigInteger -ArgumentList (, $Bytes)
}

function Format-WeiToEth {
    param([string]$WeiStr)
    $Wei = [System.Numerics.BigInteger]::Parse($WeiStr)
    $Scale = [System.Numerics.BigInteger]::Pow(10, 18)
    $Rem = [System.Numerics.BigInteger]::Zero
    $Whole = [System.Numerics.BigInteger]::DivRem($Wei, $Scale, [ref]$Rem)
    $Frac = $Rem.ToString().PadLeft(18, "0").TrimEnd("0")
    if ([string]::IsNullOrEmpty($Frac)) { $Frac = "0" }
    return "$($Whole.ToString()).$Frac"
}

function Invoke-JsonRpc {
    param([string]$Endpoint, [string]$Method, [object[]]$Params)
    $Payload = @{
        jsonrpc = "2.0"
        id      = [int](Get-Random -Minimum 1000 -Maximum 999999)
        method  = $Method
        params  = $Params
    } | ConvertTo-Json -Depth 5

    $Resp = Invoke-RestMethod -Uri $Endpoint -Method Post -ContentType "application/json" -Body $Payload -ErrorAction Stop
    if ($null -ne $Resp.PSObject.Properties["error"]) {
        throw "JSON-RPC error on ${Method}: $($Resp.error | ConvertTo-Json -Compress)"
    }
    return [string]$Resp.result
}

if (-not (Test-Path -LiteralPath $RepoDir -PathType Container)) {
    throw "Repository directory not found: $RepoDir"
}

if ($SyncOracleExcludes) {
    $OracleFile = Join-Path -Path $RepoDir -ChildPath ".oracle"
    $ExistingLines = @()
    if (Test-Path -LiteralPath $OracleFile -PathType Leaf) {
        $ExistingLines = [System.IO.File]::ReadAllLines($OracleFile, $Utf8NoBom)
    }
    $Merged = New-Object System.Collections.Generic.List[string]
    foreach ($Line in $ExistingLines) { [void]$Merged.Add($Line) }
    foreach ($DirEntry in $ScratchDirs) {
        if (-not ($Merged -contains $DirEntry)) { [void]$Merged.Add($DirEntry) }
    }
    Write-LfFile -Path $OracleFile -Content ($Merged -join "`n")
}

$CleanRpc = Resolve-CleanRpcUri -RawUri $RpcUrl
$ChainIdHex = Invoke-JsonRpc -Endpoint $CleanRpc -Method "eth_chainId" -Params @()
$BlockHex = Invoke-JsonRpc -Endpoint $CleanRpc -Method "eth_blockNumber" -Params @()
$ChainIdDec = (Convert-HexToBigInt -Hex $ChainIdHex).ToString()
$BlockDec = (Convert-HexToBigInt -Hex $BlockHex).ToString()

$AccountRows = New-Object System.Collections.Generic.List[PSObject]
foreach ($Addr in $Addresses) {
    $BalHex = Invoke-JsonRpc -Endpoint $CleanRpc -Method "eth_getBalance" -Params @($Addr, "latest")
    $CodeHex = Invoke-JsonRpc -Endpoint $CleanRpc -Method "eth_getCode" -Params @($Addr, "latest")
    $NonceHex = Invoke-JsonRpc -Endpoint $CleanRpc -Method "eth_getTransactionCount" -Params @($Addr, "latest")

    $BalWei = (Convert-HexToBigInt -Hex $BalHex).ToString()
    $NonceDec = (Convert-HexToBigInt -Hex $NonceHex).ToString()
    $HasCode = (-not [string]::IsNullOrWhiteSpace($CodeHex) -and $CodeHex -ne "0x")
    $CodeBytes = if ($HasCode) { [int](($CodeHex.Length - 2) / 2) } else { 0 }

    $Eip7702Delegation = $null
    $CleanCode = $CodeHex -replace "^0x", ""
    if ($CodeBytes -eq 23 -and $CleanCode.ToLowerInvariant().StartsWith("ef0100")) {
        $DelegateAddr = "0x" + $CleanCode.Substring(6, 40)
        $DelCodeHex = Invoke-JsonRpc -Endpoint $CleanRpc -Method "eth_getCode" -Params @($DelegateAddr, "latest")
        $DelBalHex = Invoke-JsonRpc -Endpoint $CleanRpc -Method "eth_getBalance" -Params @($DelegateAddr, "latest")
        $DelNonceHex = Invoke-JsonRpc -Endpoint $CleanRpc -Method "eth_getTransactionCount" -Params @($DelegateAddr, "latest")
        $DelBalWei = (Convert-HexToBigInt -Hex $DelBalHex).ToString()
        $DelCodeBytes = if (-not [string]::IsNullOrWhiteSpace($DelCodeHex) -and $DelCodeHex -ne "0x") { [int](($DelCodeHex.Length - 2) / 2) } else { 0 }
        $DelCodeHash = Get-StringSha256Upper -Text $DelCodeHex

        $Eip7702Delegation = [PSCustomObject]@{
            prefix_hex          = "0xef0100"
            delegate_address    = $DelegateAddr
            delegate_code_bytes = $DelCodeBytes
            delegate_code_sha256 = $DelCodeHash
            delegate_bal_wei    = $DelBalWei
            delegate_bal_eth    = Format-WeiToEth -WeiStr $DelBalWei
            delegate_nonce      = (Convert-HexToBigInt -Hex $DelNonceHex).ToString()
        }
    }

    [void]$AccountRows.Add([PSCustomObject]@{
        address          = $Addr
        balance_wei      = $BalWei
        balance_eth      = Format-WeiToEth -WeiStr $BalWei
        nonce_dec        = $NonceDec
        has_code         = $HasCode
        code_bytes       = $CodeBytes
        code_sha256      = Get-StringSha256Upper -Text $CodeHex
        eip7702_delegate = $Eip7702Delegation
    })
}

$HeadSha = "UNKNOWN"
Push-Location -LiteralPath $RepoDir
try {
    $Rev = git rev-parse HEAD 2>$null
    if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($Rev)) {
        $HeadSha = $Rev.Trim()
    }
}
finally {
    Pop-Location
}

$SnapshotObj = [PSCustomObject]@{
    observed_utc = (Get-Date).ToUniversalTime().ToString("o")
    repo_head    = $HeadSha
    rpc_url      = $CleanRpc
    chain_id_dec = $ChainIdDec
    chain_id_hex = $ChainIdHex
    block_dec    = $BlockDec
    block_hex    = $BlockHex
    accounts     = @($AccountRows)
}

$SnapshotPath = Join-Path -Path $RepoDir -ChildPath "evm_live_snapshot.json"
$ReceiptPath = Join-Path -Path $RepoDir -ChildPath "evm_live_snapshot.json.sha256"
$AuditLogPath = Join-Path -Path $RepoDir -ChildPath "evm_audit_chain.jsonl"

$JsonText = $SnapshotObj | ConvertTo-Json -Depth 8
Write-LfFile -Path $SnapshotPath -Content $JsonText
$SnapSha256 = Get-FileSha256Upper -Path $SnapshotPath
Write-LfFile -Path $ReceiptPath -Content "$SnapSha256  evm_live_snapshot.json"

$PrevHash = "GENESIS"
if (Test-Path -LiteralPath $AuditLogPath -PathType Leaf) {
    $LogLines = [System.IO.File]::ReadAllLines($AuditLogPath, $Utf8NoBom)
    if ($LogLines.Count -gt 0) {
        $LastObj = $LogLines[$LogLines.Count - 1] | ConvertFrom-Json
        if ($null -ne $LastObj.PSObject.Properties["entry_sha256"]) {
            $PrevHash = [string]$LastObj.entry_sha256
        }
    }
}

$AuditPayloadObj = [PSCustomObject]@{
    observed_utc      = $SnapshotObj.observed_utc
    repo_head         = $HeadSha
    chain_id_dec      = $ChainIdDec
    block_dec         = $BlockDec
    snapshot_sha256   = $SnapSha256
    prev_entry_sha256 = $PrevHash
}
$AuditPayloadJson = $AuditPayloadObj | ConvertTo-Json -Compress
$EntryHash = Get-StringSha256Upper -Text $AuditPayloadJson
$AuditRecord = [PSCustomObject]@{
    observed_utc      = $AuditPayloadObj.observed_utc
    repo_head         = $AuditPayloadObj.repo_head
    chain_id_dec      = $AuditPayloadObj.chain_id_dec
    block_dec         = $AuditPayloadObj.block_dec
    snapshot_sha256   = $AuditPayloadObj.snapshot_sha256
    prev_entry_sha256 = $PrevHash
    entry_sha256      = $EntryHash
} | ConvertTo-Json -Compress

$ExistingAudit = ""
if (Test-Path -LiteralPath $AuditLogPath -PathType Leaf) {
    $ExistingAudit = [System.IO.File]::ReadAllText($AuditLogPath, $Utf8NoBom)
}
Write-LfFile -Path $AuditLogPath -Content ($ExistingAudit + $AuditRecord + "`n")

if ($StageSnapshot) {
    Push-Location -LiteralPath $RepoDir
    try {
        git add evm_live_snapshot.json evm_live_snapshot.json.sha256
    }
    finally {
        Pop-Location
    }
}

[PSCustomObject]@{
    ChainId        = "$ChainIdDec ($ChainIdHex)"
    LatestBlock    = "$BlockDec ($BlockHex)"
    SnapshotPath   = $SnapshotPath
    SnapshotSha256 = $SnapSha256
    AuditEntrySha  = $EntryHash
} | Format-List

$AccountRows | Select-Object address, balance_eth, nonce_dec, has_code, code_bytes | Format-Table -AutoSize

