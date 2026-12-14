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
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$EntityName      = "ROBDOE PTY TLD"
$BioRoot         = "C:\Users\xyoai\BioMerkleOracle"
$RobclawHub      = "C:\RobclawD"
$BridgeSealFile  = Join-Path $BioRoot "CROSS_WORKSPACE_GRAND_BRIDGE_SEAL.json"
$BridgeShaFile   = "$BridgeSealFile.sha256"
$OracleStateFile = Join-Path $BioRoot "BFT_GIT_ORACLE_STATE.json"
$NftDropDir      = Join-Path $BioRoot "nft_drop"

if (-not (Test-Path $BioRoot)) { throw "BioMerkleOracle directory not found at $BioRoot" }
Set-Location $BioRoot
if (-not (Test-Path $NftDropDir)) { New-Item -ItemType Directory -Path $NftDropDir -Force | Out-Null }

function Get-SafeStreamSha256 {
    param([Parameter(Mandatory)][string]$FilePath)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $fs  = [System.IO.File]::Open($FilePath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
    try {
        return ([System.BitConverter]::ToString($sha.ComputeHash($fs)) -replace '-', '').ToLowerInvariant()
    }
    finally {
        $fs.Dispose()
        $sha.Dispose()
    }
}

function Get-StringSha256 {
    param([Parameter(Mandatory)][string]$Text)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
        return ([System.BitConverter]::ToString($sha.ComputeHash($bytes)) -replace '-', '').ToLowerInvariant()
    }
    finally {
        $sha.Dispose()
    }
}

# --- 1. AGGREGATE SUB-DOMAIN STATE ROOTS INSIDE BIOMERKLEORACLE ---
$stateBuckets = @(
    "signed_julia_states",
    "signed_kuramoto_states",
    "signed_liquidity_states",
    "signed_blackhole_crawls",
    "domain_genesis_witness",
    "monolith_seals",
    "dag_objects"
)

$bucketRoots  = [ordered]@{}
$bucketHashes = New-Object System.Collections.Generic.List[string]

Write-Host "`n[1/4] Computing BioMerkleOracle Sub-Lattice State Roots..." -ForegroundColor Cyan
foreach ($bucket in $stateBuckets) {
    $bPath = Join-Path $BioRoot $bucket
    if (Test-Path $bPath) {
        $files = Get-ChildItem -Path $bPath -Recurse -File | Where-Object {
            $_.Extension -notin @('.sha256', '.sig', '.log', '.pid', '.lock', '.bundle', '.mp4', '.MP4')
        } | Sort-Object FullName

        $leaves = New-Object System.Collections.Generic.List[string]
        foreach ($f in $files) {
            $rel = $f.FullName.Substring($bPath.Length).TrimStart('\', '/') -replace '\\', '/'
            $h   = Get-SafeStreamSha256 -FilePath $f.FullName
            $leaves.Add((Get-StringSha256 -Text "$bucket/$rel`:$h"))
        }

        $bRoot = if ($leaves.Count -gt 0) {
            Get-StringSha256 -Text ($leaves -join "|")
        } else {
            Get-StringSha256 -Text "EMPTY:$bucket"
        }

        $bucketRoots[$bucket] = @{ count = $leaves.Count; root = $bRoot }
        $bucketHashes.Add("$bucket`:$bRoot")
        Write-Host ("      {0,-26} -> {1} files | {2}..." -f $bucket, $leaves.Count, $bRoot.Substring(0, 16)) -ForegroundColor Gray
    }
}

# --- 2. BIND DOOZY TRIPLE-WITNESS SIGNATURES & ROOT SEALS ---
Write-Host "[2/4] Binding Doozy Triple-Witness Signatures & Root Seals..." -ForegroundColor Cyan
$sigFiles = Get-ChildItem -Path $BioRoot -Filter "DOOZY_WITNESS_MASTER_SEAL.json.*.sig" -File | Sort-Object Name
$witnessBindings = @()
foreach ($sf in $sigFiles) {
    $sHash = Get-SafeStreamSha256 -FilePath $sf.FullName
    $witnessBindings += @{ file = $sf.Name; sha256 = $sHash }
}

$subLatticeRoot = Get-StringSha256 -Text (($bucketHashes -join "|") + "|" + (($witnessBindings | ForEach-Object { $_.sha256 }) -join "|"))

$hubSealPath = Join-Path $RobclawHub "ROBCLAWD_4NODE_GRAND_LATTICE_SEAL.json"
$hubRoot = if (Test-Path $hubSealPath) {
    Get-SafeStreamSha256 -FilePath $hubSealPath
} else {
    Get-StringSha256 -Text "STANDALONE_BIOMERKLE_HUB"
}

$grandBridgeRoot = Get-StringSha256 -Text "BRIDGE|$EntityName|$subLatticeRoot|$hubRoot"

# --- 3. UPDATE BFT_GIT_ORACLE_STATE & CROSS_WORKSPACE_GRAND_BRIDGE_SEAL ---
Write-Host "[3/4] Writing BFT_GIT_ORACLE_STATE.json & CROSS_WORKSPACE_GRAND_BRIDGE_SEAL.json..." -ForegroundColor Cyan
$ts = [DateTime]::UtcNow.ToString("o")

$bridgePayload = [ordered]@{
    entity             = $EntityName
    node               = "BioMerkleOracle"
    timestamp_utc      = $ts
    sub_lattice_root   = $subLatticeRoot
    linked_hub_digest  = $hubRoot
    grand_bridge_root  = $grandBridgeRoot
    doozy_witness_sigs = $witnessBindings
    state_buckets      = $bucketRoots
}

$bridgePayload | ConvertTo-Json -Depth 6 | Set-Content -Path $BridgeSealFile -Encoding UTF8
$bridgeSha = Get-SafeStreamSha256 -FilePath $BridgeSealFile
"$bridgeSha  CROSS_WORKSPACE_GRAND_BRIDGE_SEAL.json" | Set-Content -Path $BridgeShaFile -Encoding ASCII

$oracleState = [ordered]@{
    entity            = $EntityName
    timestamp_utc     = $ts
    grand_bridge_root = $grandBridgeRoot
    sub_lattice_root  = $subLatticeRoot
    bridge_seal_sha   = $bridgeSha
    status            = "BFT_QUORUM_SEALED"
}
$oracleState | ConvertTo-Json -Depth 4 | Set-Content -Path $OracleStateFile -Encoding UTF8

# --- 4. GUARDRAIL & GIT PUSH ---
Write-Host "[4/4] Verifying <100MB Guardrail & Pushing BioMerkleOracle..." -ForegroundColor Cyan
$oversized = Get-ChildItem -Path $BioRoot -Recurse -File | Where-Object {
    $_.FullName -notmatch '\\(\.git|_cold_bundles_|backup_videos)(\\|$)' -and
    $_.Extension -notin @('.log', '.bundle', '.mp4', '.MP4') -and
    $_.Length -ge 100MB
}
if ($oversized) {
    throw "Push aborted: Oversized file detected ($(($oversized | ForEach-Object Name) -join ', '))."
}

$ErrorActionPreference = 'Continue'
$branch = (git rev-parse --abbrev-ref HEAD 2>$null).Trim()
if (-not $branch -or $branch -eq "HEAD") { $branch = "main" }

git add -A
if (git status --porcelain) {
    $sr = $grandBridgeRoot.Substring(0, 12)
    git commit -m "seal(biomerkle-bridge): bridge=$sr [$EntityName]"
    git tag -f "bio-bridge-$sr" -m "BioMerkleOracle Bridge Seal: $grandBridgeRoot"
    git push -u origin $branch --tags
}
$ErrorActionPreference = 'Stop'

Write-Host "`n[BIOMERKLE BRIDGE SEALED]" -ForegroundColor Yellow
Write-Host "  Sub-Lattice Root:  $subLatticeRoot" -ForegroundColor Yellow
Write-Host "  Grand Bridge Root: $grandBridgeRoot" -ForegroundColor Yellow
Write-Host "  Sidecar SHA-256:   $bridgeSha`n" -ForegroundColor Yellow

