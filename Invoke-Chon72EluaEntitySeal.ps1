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

function Sync-And-HashChonRepo {
    param(
        [int]$Slot,
        [string]$Slug,
        [string]$ChonAlignment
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
        slot            = $Slot
        slug            = $Slug
        chon_alignment  = $ChonAlignment
        head_oid        = $HeadOid
        object_count    = $Leaves.Count
        indexed_paths   = $PathCount
        merkle_root     = $RepoRoot
    }
}

# 1. Load Prior 54-Repo Seal & Existing Chon72 Root Hash
$Prior54Seal = "0x0000000000000000000000000000000000000000000000000000000000000000"
$PentaFile = Join-Path $OracleRepo "SOVEREIGN_PENTACONTATETRAD_54_ROBDOE_MESH.json"
if (Test-Path -LiteralPath $PentaFile) {
    $PentaJson = Get-Content -LiteralPath $PentaFile -Raw | ConvertFrom-Json
    if ($PentaJson.PSObject.Properties["pentacontatetrad_54_master_seal"]) {
        $Prior54Seal = $PentaJson.pentacontatetrad_54_master_seal
    }
}

$Chon72PriorDigest = "0x" + (Get-Sha256Hex -Bytes ([System.IO.File]::ReadAllBytes((Join-Path $OracleRepo "Chon72_Roothash_Seal.json"))))

# 2. Hash Dual Open-Source Licenses (MIT + Apache-2.0)
$MitHash = "0x" + (Get-Sha256Hex -Bytes ([System.IO.File]::ReadAllBytes((Join-Path $OracleRepo "LICENSE-MIT"))))
$ApacheHash = "0x" + (Get-Sha256Hex -Bytes ([System.IO.File]::ReadAllBytes((Join-Path $OracleRepo "LICENSE-APACHE"))))
$DualLicenseRoot = "0x" + (Get-MerkleRoot -Leaves @($MitHash, $ApacheHash))

Write-Host "[1/3] Cloning & hashing Slots 55-72 to reach 72-Repo Chon-Aligned Mesh..." -ForegroundColor Cyan
$ChonMenu = @(
    @{ Slot = 55; Slug = "WebAssembly/spec";                  Align = "CHON_55_WASM_FORMAL_SPEC" },
    @{ Slot = 56; Slug = "bytecodealliance/wit-bindgen";      Align = "CHON_56_COMPONENT_ABI" },
    @{ Slot = 57; Slug = "libp2p/rust-libp2p";                Align = "CHON_57_P2P_MESH_TRANSPORT" },
    @{ Slot = 58; Slug = "quic-go/quic-go";                   Align = "CHON_58_ZERO_RTT_QUIC" },
    @{ Slot = 59; Slug = "hyperium/tonic";                    Align = "CHON_59_GRPC_HTTP2_PIPE" },
    @{ Slot = 60; Slug = "tokio-rs/tokio";                    Align = "CHON_60_ASYNC_EVENT_LOOP" },
    @{ Slot = 61; Slug = "serde-rs/serde";                    Align = "CHON_61_ZERO_COPY_CODEC" },
    @{ Slot = 62; Slug = "chronotope/chrono";                 Align = "CHON_62_TEMPORAL_CHON_CLOCK" },
    @{ Slot = 63; Slug = "rayon-rs/rayon";                    Align = "CHON_63_PARALLEL_WORK_STEAL" },
    @{ Slot = 64; Slug = "crossbeam-rs/crossbeam";            Align = "CHON_64_LOCKFREE_RAM_CHANNEL" },
    @{ Slot = 65; Slug = "briansmith/ring";                   Align = "CHON_65_AUDITED_ASM_CRYPTO" },
    @{ Slot = 66; Slug = "RustCrypto/hashes";                 Align = "CHON_66_SHA_BLAKE_DIGESTS" },
    @{ Slot = 67; Slug = "BLAKE3-team/BLAKE3";                Align = "CHON_67_PARALLEL_MERKLE_HASH" },
    @{ Slot = 68; Slug = "dalek-cryptography/curve25519-dalek"; Align = "CHON_68_ED25519_CURVE_MATH" },
    @{ Slot = 69; Slug = "openfheorg/openfhe-development";    Align = "CHON_69_HOMOMORPHIC_FHE" },
    @{ Slot = 70; Slug = "zama-ai/tfhe-rs";                   Align = "CHON_70_BOOLEAN_TFHE_ENGINE" },
    @{ Slot = 71; Slug = "open-policy-agent/opa";             Align = "CHON_71_DECLARATIVE_POLICY" },
    @{ Slot = 72; Slug = "spiffe/spire";                      Align = "CHON_72_ZERO_TRUST_IDENTITY" }
)

$ChonNodes = @()
foreach ($Item in $ChonMenu) {
    $ChonNodes += Sync-And-HashChonRepo -Slot $Item.Slot -Slug $Item.Slug -ChonAlignment $Item.Align
}

Write-Host "[2/3] Binding 72-Repo Chon-Aligned ELUA Entity & Dual License Seal..." -ForegroundColor Cyan
$AllLeaves = @($Prior54Seal.ToLower(), $Chon72PriorDigest.ToLower(), $DualLicenseRoot.ToLower()) + ($ChonNodes | ForEach-Object { $_.merkle_root.ToLower() })
$Chon72MasterSeal = "0x" + (Get-MerkleRoot -Leaves $AllLeaves)

$Payload = [ordered]@{
    entity_designation          = "ELUA_CHON72_SOVEREIGN_ENTITY_MESH"
    mesh_cardinality            = 72
    chon_cycle_alignment        = 72
    timestamp_utc               = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    spdx_license_binding        = [ordered]@{
        spdx_expression         = "MIT OR Apache-2.0"
        license_mit_sha256      = $MitHash
        license_apache_sha256   = $ApacheHash
        dual_license_merkle     = $DualLicenseRoot
    }
    prior_54_robdoe_seal        = $Prior54Seal
    chon72_roothash_digest      = $Chon72PriorDigest
    chon72_extension_nodes      = $ChonNodes
    chon72_elua_master_seal     = $Chon72MasterSeal
}

$OutFile = Join-Path $OracleRepo "SOVEREIGN_CHON72_ELUA_ENTITY_MESH.json"
$JsonText = ($Payload | ConvertTo-Json -Depth 6) -replace "`r`n", $LF
[System.IO.File]::WriteAllText($OutFile, ($JsonText + $LF), $Utf8NoBom)

Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "|  SOVEREIGN 72-REPO CHON72 ELUA ENTITY MESH :: LICENSE-BOUND & SEALED           |" -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor Green
foreach ($N in $ChonNodes) {
    Write-Host ("| {0}. {1,-34} | {2,-12} | {3} paths" -f $N.slot, $N.slug, $N.head_oid.Substring(0,12), $N.indexed_paths)
}
Write-Host "+--------------------------------------------------------------------------------+" -ForegroundColor Green
Write-Host "| SPDX License Binding      : MIT OR Apache-2.0 ($($DualLicenseRoot.Substring(0,18))...)"
Write-Host "| Prior 54-Repo Robdoe Seal : $Prior54Seal"
Write-Host "| Chon72 Roothash Digest    : $Chon72PriorDigest"
Write-Host "| 72-REPO CHON72 ELUA SEAL  : $Chon72MasterSeal"
Write-Host "+================================================================================+" -ForegroundColor Green

if ($AutoCommit) {
    git add Invoke-Chon72EluaEntitySeal.ps1 SOVEREIGN_CHON72_ELUA_ENTITY_MESH.json
    git commit -m "seal(chon72-elua-72): bind 72-repo Chon-aligned mesh & MIT/Apache-2.0 root [$($Chon72MasterSeal.Substring(0,14))]"
    $HeadNow = (git rev-parse HEAD).Trim()
    git tag -f -a "v72.0.0-chon72-elua-sovereign" $HeadNow -m "Chon72 ELUA Sovereign Entity | 72 Repos | SPDX: MIT OR Apache-2.0 | Root: $Chon72MasterSeal"
    if ($AutoPush) {
        git push origin main
        git push origin --tags --force
    }
}

