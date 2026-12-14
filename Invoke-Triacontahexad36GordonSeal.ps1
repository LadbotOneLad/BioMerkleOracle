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

function Sync-And-HashHardRepo {
    param(
        [int]$Slot,
        [string]$Slug,
        [string]$CourseRole
    )
    $FolderName = $Slug.Split('/')[1]
    $TargetDir = Join-Path $BaseDir $FolderName

    if (-not (Test-Path -LiteralPath $TargetDir)) {
        Write-Host "[*] Plating Slot $Slot ($Slug) via partial shallow clone..." -ForegroundColor Yellow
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
        slot         = $Slot
        slug         = $Slug
        course_role  = $CourseRole
        head_oid     = $HeadOid
        object_count = $Leaves.Count
        indexed_paths = $PathCount
        merkle_root  = $RepoRoot
    }
}

$Prior23Seal = "0xb52c2a8e0a44eb56d052f476848ab0cc9e862fcb3e597221c2ec701debf08937"
$IcosFile = Join-Path $OracleRepo "SOVEREIGN_ICOSAKAITRIAD_23_TENET_MESH.json"
if (Test-Path -LiteralPath $IcosFile) {
    $IcosJson = Get-Content -LiteralPath $IcosFile -Raw | ConvertFrom-Json
    if ($IcosJson.PSObject.Properties["icosakaitriad_master_seal"]) {
        $Prior23Seal = $IcosJson.icosakaitriad_master_seal
    }
}

Write-Host "[1/3] Firing up the kitchen: cloning & hashing 13 Heavy-Iron Repos (Slots 24-36)..." -ForegroundColor Cyan
$Menu = @(
    @{ Slot = 24; Slug = "torvalds/linux";                  Role = "Monolithic OS Kernel" },
    @{ Slot = 25; Slug = "llvm/llvm-project";               Role = "Compiler & IR Optimizer" },
    @{ Slot = 26; Slug = "rust-lang/rust";                  Role = "Memory-Safe Systems Compiler" },
    @{ Slot = 27; Slug = "ziglang/zig";                     Role = "Comptime Systems Toolchain" },
    @{ Slot = 28; Slug = "seL4/seL4";                       Role = "Formally Verified Microkernel" },
    @{ Slot = 29; Slug = "leanprover/lean4";                Role = "Interactive Theorem Prover" },
    @{ Slot = 30; Slug = "ethereum/go-ethereum";            Role = "EVM Execution & MPT Engine" },
    @{ Slot = 31; Slug = "paradigmxyz/reth";                Role = "High-Throughput Rust EVM Node" },
    @{ Slot = 32; Slug = "anza-xyz/agave";                  Role = "Tower BFT & PoH Validator" },
    @{ Slot = 33; Slug = "arkworks-rs/snark";               Role = "Zero-Knowledge zkSNARK Algebra" },
    @{ Slot = 34; Slug = "firecracker-microvm/firecracker"; Role = "KVM Bare-Metal MicroVM VMM" },
    @{ Slot = 35; Slug = "cockroachdb/cockroach";           Role = "Distributed Raft SQL Engine" },
    @{ Slot = 36; Slug = "ggerganov/llama.cpp";             Role = "C/C++ Quantized Tensor Engine" }
)

$HardNodes = @()
foreach ($Item in $Menu) {
    $HardNodes += Sync-And-HashHardRepo -Slot $Item.Slot -Slug $Item.Slug -CourseRole $Item.Role
}

Write-Host "[2/3] Tempering the 36-Repo Triacontahexad Master Root..." -ForegroundColor Cyan
$AllLeaves = @($Prior23Seal.ToLower()) + ($HardNodes | ForEach-Object { $_.merkle_root.ToLower() })
$TriacontahexadSeal = "0x" + (Get-MerkleRoot -Leaves $AllLeaves)

$Payload = [ordered]@{
    entity_designation         = "ELUA_TRIACONTAHEXAD_36_REPO_HEAVY_IRON_MESH"
    mesh_cardinality           = 36
    timestamp_utc              = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    prior_23_icosakaitriad_seal = $Prior23Seal
    heavy_iron_nodes           = $HardNodes
    triacontahexad_master_seal = $TriacontahexadSeal
}

$OutFile = Join-Path $OracleRepo "SOVEREIGN_TRIACONTAHEXAD_36_GORDON_MESH.json"
$JsonText = ($Payload | ConvertTo-Json -Depth 6) -replace "`r`n", $LF
[System.IO.File]::WriteAllText($OutFile, ($JsonText + $LF), $Utf8NoBom)

Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "|  SOVEREIGN 36-REPO TRIACONTAHEXAD MESH :: SERVICE PLEASE!                      |" -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor Green
foreach ($N in $HardNodes) {
    Write-Host ("| {0}. {1,-31} | {2,-12} | {3} paths" -f $N.slot, $N.slug, $N.head_oid.Substring(0,12), $N.indexed_paths)
}
Write-Host "+--------------------------------------------------------------------------------+" -ForegroundColor Green
Write-Host "| Prior 23-Repo Master Seal : $Prior23Seal"
Write-Host "| 36-REPO MASTER SEAL       : $TriacontahexadSeal"
Write-Host "+================================================================================+" -ForegroundColor Green

if ($AutoCommit) {
    git add Invoke-Triacontahexad36GordonSeal.ps1 SOVEREIGN_TRIACONTAHEXAD_36_GORDON_MESH.json
    git commit -m "seal(triacontahexad-36): bind 13 heavy-iron systems repos [$($TriacontahexadSeal.Substring(0,14))]"
    if ($AutoPush) {
        git push
    }
}

