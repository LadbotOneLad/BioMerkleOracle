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

function Sync-And-HashOctadRepo {
    param(
        [int]$Slot,
        [string]$Slug,
        [string]$DomainRole
    )
    $FolderName = $Slug.Split('/')[1]
    $TargetDir = Join-Path $BaseDir $FolderName

    if (-not (Test-Path -LiteralPath $TargetDir)) {
        Write-Host "[*] Partial-cloning Slot $Slot ($Slug) via GitHub CLI..." -ForegroundColor Yellow
        gh repo clone $Slug $TargetDir -- --depth 1 --filter=blob:none --no-checkout | Out-Null
    } else {
        git -C $TargetDir fetch --depth 1 --filter=blob:none origin | Out-Null
    }

    git -C $TargetDir config core.protectNTFS false | Out-Null
    git -C $TargetDir sparse-checkout init --no-cone | Out-Null
    git -C $TargetDir sparse-checkout set "/*" "!:TEMP*" "!.github/**" | Out-Null
    git -C $TargetDir checkout -f HEAD | Out-Null

    $HeadOid = (git -C $TargetDir rev-parse HEAD).Trim()
    $RawObjects = git -C $TargetDir rev-list --objects --all
    $Leaves = @()
    $PathCount = 0
    foreach ($Line in $RawObjects) {
        if ($Line -match "^([0-9a-f]{40})(?:\s+(.*))?$") {
            $Oid = $Matches[1]
            $ObjPath = $Matches[2]
            if ($ObjPath) { $PathCount++ }
            $Leaves += (Get-Sha256Hex -Bytes ([System.Text.Encoding]::UTF8.GetBytes("$Slug|$Oid|$ObjPath")))
        }
    }

    $RepoRoot = "0x" + (Get-MerkleRoot -Leaves $Leaves)
    return [ordered]@{
        slot          = $Slot
        slug          = $Slug
        domain_role   = $DomainRole
        head_oid      = $HeadOid
        object_count  = $Leaves.Count
        indexed_paths = $PathCount
        merkle_root   = $RepoRoot
    }
}

$Prior36Seal = "0x0000000000000000000000000000000000000000000000000000000000000000"
$TriacontaFile = Join-Path $OracleRepo "SOVEREIGN_TRIACONTAHEXAD_36_GORDON_MESH.json"
if (Test-Path -LiteralPath $TriacontaFile) {
    $TriacontaJson = Get-Content -LiteralPath $TriacontaFile -Raw | ConvertFrom-Json
    if ($TriacontaJson.PSObject.Properties["triacontahexad_master_seal"]) {
        $Prior36Seal = $TriacontaJson.triacontahexad_master_seal
    }
}

Write-Host "[1/3] Cloning & hashing 8 Post-Quantum, zkVM & Deterministic Systems Repos (Slots 37-44)..." -ForegroundColor Cyan
$OctadMenu = @(
    @{ Slot = 37; Slug = "open-quantum-safe/liboqs";    Role = "Post-Quantum Lattice Cryptography" },
    @{ Slot = 38; Slug = "risc0/risc0";                 Role = "RISC-V Zero-Knowledge Proof VM" },
    @{ Slot = 39; Slug = "tigerbeetle/tigerbeetle";     Role = "Deterministic Simulation Consensus" },
    @{ Slot = 40; Slug = "project-everest/hacl-star";   Role = "Formally Verified F* Crypto Primitives" },
    @{ Slot = 41; Slug = "cilium/ebpf";                 Role = "Kernel-Level eBPF Security Telemetry" },
    @{ Slot = 42; Slug = "apache/arrow";                Role = "Zero-Copy Columnar RAM Transport" },
    @{ Slot = 43; Slug = "tikv/tikv";                   Role = "Distributed Raft Key-Value Engine" },
    @{ Slot = 44; Slug = "FiloSottile/age";             Role = "Modern X25519 Stream Encryption" }
)

$OctadNodes = @()
foreach ($Item in $OctadMenu) {
    $OctadNodes += Sync-And-HashOctadRepo -Slot $Item.Slot -Slug $Item.Slug -DomainRole $Item.Role
}

Write-Host "[2/3] Sealing 44-Repo Tetracontatetrad Master Root..." -ForegroundColor Cyan
$AllLeaves = @($Prior36Seal.ToLower()) + ($OctadNodes | ForEach-Object { $_.merkle_root.ToLower() })
$TetracontatetradSeal = "0x" + (Get-MerkleRoot -Leaves $AllLeaves)

$Payload = [ordered]@{
    entity_designation             = "ELUA_TETRACONTATETRAD_44_REPO_SOVEREIGN_MESH"
    mesh_cardinality               = 44
    timestamp_utc                  = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    prior_36_triacontahexad_seal   = $Prior36Seal
    octad_extension_nodes          = $OctadNodes
    tetracontatetrad_master_seal   = $TetracontatetradSeal
}

$OutFile = Join-Path $OracleRepo "SOVEREIGN_TETRACONTATETRAD_44_MESH.json"
$JsonText = ($Payload | ConvertTo-Json -Depth 6) -replace "`r`n", $LF
[System.IO.File]::WriteAllText($OutFile, ($JsonText + $LF), $Utf8NoBom)

Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "|  SOVEREIGN 44-REPO TETRACONTATETRAD MESH :: 8 NEW IRON NODES SEALED            |" -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor Green
foreach ($N in $OctadNodes) {
    Write-Host ("| {0}. {1,-28} | {2,-12} | {3} paths" -f $N.slot, $N.slug, $N.head_oid.Substring(0,12), $N.indexed_paths)
}
Write-Host "+--------------------------------------------------------------------------------+" -ForegroundColor Green
Write-Host "| Prior 36-Repo Master Seal : $Prior36Seal"
Write-Host "| 44-REPO MASTER SEAL       : $TetracontatetradSeal"
Write-Host "+================================================================================+" -ForegroundColor Green

if ($AutoCommit) {
    git add Invoke-Tetracontatetrad44MerkleSeal.ps1 SOVEREIGN_TETRACONTATETRAD_44_MESH.json
    git commit -m "seal(tetracontatetrad-44): bind 8 PQC/zkVM/eBPF repos [$($TetracontatetradSeal.Substring(0,14))]"
    if ($AutoPush) {
        git push
    }
}

