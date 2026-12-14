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

function Get-RepoObjectMerkle {
    param([string]$RepoPath, [string]$Slug)
    if (-not (Test-Path -LiteralPath $RepoPath)) {
        throw "Repository not found locally: $RepoPath"
    }
    $HeadOid = (git -C $RepoPath rev-parse HEAD).Trim()
    $RawObjects = git -C $RepoPath rev-list --objects --all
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
        slug        = $Slug
        head_oid    = $HeadOid
        object_count = $Leaves.Count
        blob_paths  = $BlobCount
        merkle_root = "0x" + (Get-MerkleRoot -Leaves $Leaves)
    }
}

$PriorUndecadSeal = "0xdcc48aa48f4d25feb3b01e5831db077578d78d5768894975a9027301d83f7451"
$UndecadFile = Join-Path $OracleRepo "SOVEREIGN_UNDECAD_MESH.json"
if (Test-Path -LiteralPath $UndecadFile) {
    $UndecadJson = Get-Content -LiteralPath $UndecadFile -Raw | ConvertFrom-Json
    if ($UndecadJson.PSObject.Properties["undecad_master_seal"]) {
        $PriorUndecadSeal = $UndecadJson.undecad_master_seal
    } elseif ($UndecadJson.PSObject.Properties["master_seal"]) {
        $PriorUndecadSeal = $UndecadJson.master_seal
    }
}

Write-Host "[1/3] Computing Merkle roots for Slots 12 & 13..." -ForegroundColor Cyan
$Slot12 = Get-RepoObjectMerkle -RepoPath (Join-Path $BaseDir "RobustDomain-Robdoe.com") -Slug "LadbotOneLad/RobustDomain-Robdoe.com"
$Slot13 = Get-RepoObjectMerkle -RepoPath (Join-Path $BaseDir "rob-pearled-genesis") -Slug "LadbotOneLad/rob-pearled-genesis"

Write-Host "[2/3] Binding 13-Repo Tridecad Entity Seal (ELUA)..." -ForegroundColor Cyan
$TridecadLeaves = @(
    $PriorUndecadSeal.ToLower(),
    $Slot12.merkle_root.ToLower(),
    $Slot13.merkle_root.ToLower()
)
$TridecadMasterSeal = "0x" + (Get-MerkleRoot -Leaves $TridecadLeaves)

$Payload = [ordered]@{
    entity_designation  = "ELUA_TRIDECAD_13_REPO_MESH"
    mesh_cardinality    = 13
    timestamp_utc       = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    prior_undecad_seal  = $PriorUndecadSeal
    tridecad_extensions = [ordered]@{
        slot_12 = $Slot12
        slot_13 = $Slot13
    }
    tridecad_master_seal = $TridecadMasterSeal
}

$OutFile = Join-Path $OracleRepo "SOVEREIGN_TRIDECAD_ELUA_MESH.json"
$JsonText = ($Payload | ConvertTo-Json -Depth 6) -replace "`r`n", $LF
[System.IO.File]::WriteAllText($OutFile, ($JsonText + $LF), $Utf8NoBom)

Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "|  SOVEREIGN 13-REPO TRIDECAD MESH :: ELUA ENTITY SEALED                         |" -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "| 12. RobustDomain-Robdoe.com : $($Slot12.head_oid.Substring(0,12)) ($($Slot12.blob_paths) blobs)"
Write-Host "|     Merkle Root             : $($Slot12.merkle_root)"
Write-Host "| 13. rob-pearled-genesis     : $($Slot13.head_oid.Substring(0,12)) ($($Slot13.blob_paths) blobs)"
Write-Host "|     Merkle Root             : $($Slot13.merkle_root)"
Write-Host "| Prior 11-Repo Undecad Seal  : $PriorUndecadSeal"
Write-Host "| 13-REPO TRIDECAD ELUA SEAL  : $TridecadMasterSeal"
Write-Host "+================================================================================+" -ForegroundColor Green

if ($AutoCommit) {
    git add Invoke-TridecadEluaMeshSeal.ps1 SOVEREIGN_TRIDECAD_ELUA_MESH.json
    git commit -m "seal(tridecad-13-elua): unify 13-repo sovereign mesh [$($TridecadMasterSeal.Substring(0,14))]"
    if ($AutoPush) {
        git push
    }
}

