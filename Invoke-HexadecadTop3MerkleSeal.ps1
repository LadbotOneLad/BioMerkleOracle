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
    [string]$BaseDir = "C:\Users\xyoai",
    [string]$OracleRepo = "C:\Users\xyoai\BioMerkleOracle",
    [switch]$AutoCommit,
    [switch]$AutoPush
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Set-Location -LiteralPath $OracleRepo
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$LF = [string][char]10

function Get-Sha256Hex {
    param([byte[]]$Bytes)
    $Sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        return ([System.BitConverter]::ToString($Sha.ComputeHash($Bytes))).Replace("-", "").ToLower()
    } finally {
        $Sha.Dispose()
    }
}

function Get-MerkleRoot {
    param([string[]]$Leaves)
    if (-not $Leaves -or $Leaves.Count -eq 0) {
        return ("0" * 64)
    }
    $Level = [System.Collections.Generic.List[string]]::new()
    foreach ($Leaf in ($Leaves | Sort-Object)) {
        $Level.Add($Leaf.ToLower())
    }
    while ($Level.Count -gt 1) {
        $NextLevel = [System.Collections.Generic.List[string]]::new()
        for ($i = 0; $i -lt $Level.Count; $i += 2) {
            $Left = $Level[$i]
            $Right = if (($i + 1) -lt $Level.Count) { $Level[$i + 1] } else { $Left }
            $Combined = [System.Text.Encoding]::UTF8.GetBytes($Left + $Right)
            $NextLevel.Add((Get-Sha256Hex -Bytes $Combined))
        }
        $Level = $NextLevel
    }
    return $Level[0]
}

function Sync-And-HashRepo {
    param([string]$Slug, [int]$Rank)
    $FolderName = $Slug.Split('/')[1]
    $TargetDir = Join-Path $BaseDir $FolderName

    if (-not (Test-Path -LiteralPath $TargetDir)) {
        Write-Host "[*] Shallow-cloning #$Rank $Slug via GitHub CLI..." -ForegroundColor Yellow
        gh repo clone $Slug $TargetDir -- --depth 1 --no-checkout | Out-Null
    } else {
        git -C $TargetDir fetch --depth 1 origin | Out-Null
    }

    git -C $TargetDir sparse-checkout init --no-cone | Out-Null
    git -C $TargetDir sparse-checkout set "/*" "!:TEMP*" | Out-Null
    git -C $TargetDir checkout -f HEAD | Out-Null

    $HeadOid = (git -C $TargetDir rev-parse HEAD).Trim()
    $RawObjects = git -C $TargetDir rev-list --objects --all
    $Leaves = @()
    $BlobCount = 0
    foreach ($Line in $RawObjects) {
        if ($Line -match "^([0-9a-f]{40})(?:\s+(.*))?$") {
            $Oid = $Matches[1]
            $ObjPath = $Matches[2]
            if ($ObjPath) { $BlobCount++ }
            $Leaves += (Get-Sha256Hex -Bytes ([System.Text.Encoding]::UTF8.GetBytes("$Slug|$Oid|$ObjPath")))
        }
    }

    return [ordered]@{
        github_star_rank = $Rank
        slug             = $Slug
        head_oid         = $HeadOid
        object_count     = $Leaves.Count
        blob_paths       = $BlobCount
        merkle_root      = "0x" + (Get-MerkleRoot -Leaves $Leaves)
    }
}

$PriorTridecadSeal = "0x2754b375de7bc53e2fc70bbb67e4bf5561e3cdedaa9292a5bec08bfa7cd2d865"
$TridecadFile = Join-Path $OracleRepo "SOVEREIGN_TRIDECAD_ELUA_MESH.json"
if (Test-Path -LiteralPath $TridecadFile) {
    $TridecadJson = Get-Content -LiteralPath $TridecadFile -Raw | ConvertFrom-Json
    if ($TridecadJson.PSObject.Properties["tridecad_master_seal"]) {
        $PriorTridecadSeal = $TridecadJson.tridecad_master_seal
    }
}

Write-Host "[1/3] Cloning & hashing GitHub Top 3 Most-Starred Repositories..." -ForegroundColor Cyan
$Slot14 = Sync-And-HashRepo -Slug "codecrafters-io/build-your-own-x" -Rank 1
$Slot15 = Sync-And-HashRepo -Slug "sindresorhus/awesome" -Rank 2
$Slot16 = Sync-And-HashRepo -Slug "public-apis/public-apis" -Rank 3

Write-Host "[2/3] Binding 16-Repo Hexadecad Merkle DAG Seal..." -ForegroundColor Cyan
$HexadecadLeaves = @(
    $PriorTridecadSeal.ToLower(),
    $Slot14.merkle_root.ToLower(),
    $Slot15.merkle_root.ToLower(),
    $Slot16.merkle_root.ToLower()
)
$HexadecadMasterSeal = "0x" + (Get-MerkleRoot -Leaves $HexadecadLeaves)

$Payload = [ordered]@{
    entity_designation    = "ELUA_HEXADECAD_16_REPO_TOP3_MESH"
    mesh_cardinality      = 16
    timestamp_utc         = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    prior_tridecad_seal   = $PriorTridecadSeal
    github_top3_anchors   = [ordered]@{
        slot_14_rank1 = $Slot14
        slot_15_rank2 = $Slot15
        slot_16_rank3 = $Slot16
    }
    hexadecad_master_seal = $HexadecadMasterSeal
}

$OutFile = Join-Path $OracleRepo "SOVEREIGN_HEXADECAD_16_MESH.json"
$JsonText = ($Payload | ConvertTo-Json -Depth 6) -replace "`r`n", $LF
[System.IO.File]::WriteAllText($OutFile, ($JsonText + $LF), $Utf8NoBom)

Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "|  SOVEREIGN 16-REPO HEXADECAD MESH :: TOP 3 GITHUB ANCHORS SEALED               |" -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "| 14. [Rank #1] build-your-own-x : $($Slot14.head_oid.Substring(0,12)) ($($Slot14.blob_paths) blobs)"
Write-Host "|     Merkle Root                : $($Slot14.merkle_root)"
Write-Host "| 15. [Rank #2] awesome          : $($Slot15.head_oid.Substring(0,12)) ($($Slot15.blob_paths) blobs)"
Write-Host "|     Merkle Root                : $($Slot15.merkle_root)"
Write-Host "| 16. [Rank #3] public-apis      : $($Slot16.head_oid.Substring(0,12)) ($($Slot16.blob_paths) blobs)"
Write-Host "|     Merkle Root                : $($Slot16.merkle_root)"
Write-Host "| Prior 13-Repo Tridecad Seal    : $PriorTridecadSeal"
Write-Host "| 16-REPO HEXADECAD MASTER SEAL  : $HexadecadMasterSeal"
Write-Host "+================================================================================+" -ForegroundColor Green

if ($AutoCommit) {
    git add Invoke-HexadecadTop3MerkleSeal.ps1 SOVEREIGN_HEXADECAD_16_MESH.json
    git commit -m "seal(hexadecad-16): bind GitHub Top 3 repos into ELUA Merkle DAG [$($HexadecadMasterSeal.Substring(0,14))]"
    if ($AutoPush) {
        git push
    }
}

