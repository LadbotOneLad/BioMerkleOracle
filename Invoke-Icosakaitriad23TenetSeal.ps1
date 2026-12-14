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

function Sync-And-HashTenetRepo {
    param(
        [int]$Slot,
        [string]$Slug,
        [string]$TenetId,
        [string]$TenetRule
    )
    $FolderName = $Slug.Split('/')[1]
    $TargetDir = Join-Path $BaseDir $FolderName

    if (-not (Test-Path -LiteralPath $TargetDir)) {
        Write-Host "[*] Shallow-cloning Slot $Slot ($Slug) via GitHub CLI..." -ForegroundColor Yellow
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

    $RepoRoot = "0x" + (Get-MerkleRoot -Leaves $Leaves)
    $TenetBoundHash = "0x" + (Get-Sha256Hex -Bytes ([System.Text.Encoding]::UTF8.GetBytes("$TenetId|$TenetRule|$HeadOid|$RepoRoot")))

    # Tenet Logic Verification: requires valid 40-char HEAD OID, >0 objects, and non-zero Merkle root
    $TenetVerified = ($HeadOid.Length -eq 40) -and ($Leaves.Count -gt 0) -and ($RepoRoot -ne ("0x" + ("0" * 64)))
    if (-not $TenetVerified) {
        throw "Tenet verification failed for Slot $Slot ($Slug)"
    }

    return [ordered]@{
        slot             = $Slot
        slug             = $Slug
        tenet_id         = $TenetId
        tenet_principle  = $TenetRule
        tenet_status     = "VERIFIED"
        head_oid         = $HeadOid
        object_count     = $Leaves.Count
        blob_paths       = $BlobCount
        merkle_root      = $RepoRoot
        tenet_bound_hash = $TenetBoundHash
    }
}

$PriorHexadecadSeal = "0x0000000000000000000000000000000000000000000000000000000000000000"
$HexFile = Join-Path $OracleRepo "SOVEREIGN_HEXADECAD_16_MESH.json"
if (Test-Path -LiteralPath $HexFile) {
    $HexJson = Get-Content -LiteralPath $HexFile -Raw | ConvertFrom-Json
    if ($HexJson.PSObject.Properties["hexadecad_master_seal"]) {
        $PriorHexadecadSeal = $HexJson.hexadecad_master_seal
    }
}

Write-Host "[1/4] Cloning & verifying 7 Tenet Repositories (Slots 17-23)..." -ForegroundColor Cyan
$Specs = @(
    @{ Slot = 17; Slug = "ipfs/kubo";               Id = "TENET_I_DAG";       Rule = "Content-Addressed Merkle-DAG Immutability" },
    @{ Slot = 18; Slug = "cometbft/cometbft";       Id = "TENET_II_BFT";      Rule = "Byzantine Fault Tolerant State Replication" },
    @{ Slot = 19; Slug = "bitcoin/bitcoin";         Id = "TENET_III_MERKLE";  Rule = "Cryptographic Merkle Header Attestation" },
    @{ Slot = 20; Slug = "espressif/esp-idf";       Id = "TENET_IV_HARDWARE"; Rule = "Sovereign Edge Microcontroller Execution" },
    @{ Slot = 21; Slug = "arendst/Tasmota";         Id = "TENET_V_LOCAL_IOT"; Rule = "Zero-Cloud Local Device Actuation" },
    @{ Slot = 22; Slug = "PowerShell/PowerShell";   Id = "TENET_VI_RUNTIME";  Rule = "Deterministic Pipeline Automation" },
    @{ Slot = 23; Slug = "OWASP/CheatSheetSeries";  Id = "TENET_VII_DEFENSE"; Rule = "Defensive Security Hardening Standards" }
)

$Nodes = @()
foreach ($S in $Specs) {
    $Nodes += Sync-And-HashTenetRepo -Slot $S.Slot -Slug $S.Slug -TenetId $S.Id -TenetRule $S.Rule
}

Write-Host "[2/4] Computing Tangled Cross-Link Braid across all 7 nodes + Prior 16-Repo Seal..." -ForegroundColor Cyan
$TangledChain = @()
$Ring = @($PriorHexadecadSeal) + ($Nodes | ForEach-Object { $_.tenet_bound_hash })
for ($i = 0; $i -lt $Ring.Count; $i++) {
    $Current = $Ring[$i]
    $Next = $Ring[($i + 1) % $Ring.Count]
    $Opposite = $Ring[($i + 4) % $Ring.Count]
    $BraidHash = "0x" + (Get-Sha256Hex -Bytes ([System.Text.Encoding]::UTF8.GetBytes("TANGLE|$i|$Current|$Next|$Opposite")))
    $TangledChain += [ordered]@{
        braid_index   = $i
        primary_node  = $Current
        forward_link  = $Next
        cross_tangle  = $Opposite
        braid_digest  = $BraidHash
    }
}
$TangledBraidRoot = "0x" + (Get-MerkleRoot -Leaves ($TangledChain | ForEach-Object { $_.braid_digest }))

Write-Host "[3/4] Sealing 23-Repo Icosikaitriad Master Root..." -ForegroundColor Cyan
$MasterLeaves = @($PriorHexadecadSeal, $TangledBraidRoot) + ($Nodes | ForEach-Object { $_.merkle_root })
$IcosakaitriadMasterSeal = "0x" + (Get-MerkleRoot -Leaves $MasterLeaves)

$Payload = [ordered]@{
    entity_designation        = "ELUA_ICOSAKAITRIAD_23_REPO_TANGLED_TENET_MESH"
    mesh_cardinality          = 23
    timestamp_utc             = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    prior_hexadecad_16_seal   = $PriorHexadecadSeal
    tenet_architecture_nodes  = $Nodes
    tangled_cross_link_braid  = [ordered]@{
        topology         = "TOROIDAL_CROSS_BRAID_8_POINT"
        braid_merkle_root = $TangledBraidRoot
        links            = $TangledChain
    }
    icosakaitriad_master_seal = $IcosakaitriadMasterSeal
}

$OutFile = Join-Path $OracleRepo "SOVEREIGN_ICOSAKAITRIAD_23_TENET_MESH.json"
$JsonText = ($Payload | ConvertTo-Json -Depth 7) -replace "`r`n", $LF
[System.IO.File]::WriteAllText($OutFile, ($JsonText + $LF), $Utf8NoBom)

Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "|  SOVEREIGN 23-REPO ICOSAKAITRIAD MESH :: TANGLED & TENET LOGIC SEALED          |" -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor Green
foreach ($N in $Nodes) {
    Write-Host ("| {0}. {1,-24} | {2,-17} | {3}" -f $N.slot, $N.slug, $N.tenet_id, $N.tenet_bound_hash.Substring(0,18))
}
Write-Host "+--------------------------------------------------------------------------------+" -ForegroundColor Green
Write-Host "| Tangled Cross-Braid Root : $TangledBraidRoot"
Write-Host "| Prior 16-Repo Hex Seal   : $PriorHexadecadSeal"
Write-Host "| 23-REPO MASTER SEAL      : $IcosakaitriadMasterSeal"
Write-Host "+================================================================================+" -ForegroundColor Green

if ($AutoCommit) {
    git add Invoke-Icosakaitriad23TenetSeal.ps1 SOVEREIGN_ICOSAKAITRIAD_23_TENET_MESH.json
    git commit -m "seal(icosakaitriad-23): bind 7 tenet repos with tangled cross-braid [$($IcosakaitriadMasterSeal.Substring(0,14))]"
    if ($AutoPush) {
        git push
    }
}

