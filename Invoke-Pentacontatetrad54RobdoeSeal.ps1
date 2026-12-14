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

function Sync-And-HashDecadRepo {
    param(
        [int]$Slot,
        [string]$Slug,
        [string]$CapstoneRole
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
        capstone_role = $CapstoneRole
        head_oid      = $HeadOid
        object_count  = $Leaves.Count
        indexed_paths = $PathCount
        merkle_root   = $RepoRoot
    }
}

$Prior44Seal = "0x0000000000000000000000000000000000000000000000000000000000000000"
$TetraFile = Join-Path $OracleRepo "SOVEREIGN_TETRACONTATETRAD_44_MESH.json"
if (Test-Path -LiteralPath $TetraFile) {
    $TetraJson = Get-Content -LiteralPath $TetraFile -Raw | ConvertFrom-Json
    if ($TetraJson.PSObject.Properties["tetracontatetrad_master_seal"]) {
        $Prior44Seal = $TetraJson.tetracontatetrad_master_seal
    }
}

Write-Host "[1/3] Cloning & hashing Slots 45-54 to reach Robdoe's 54-Repo Number..." -ForegroundColor Cyan
$DecadMenu = @(
    @{ Slot = 45; Slug = "bytecodealliance/wasmtime"; Role = "WebAssembly Security Sandbox" },
    @{ Slot = 46; Slug = "tailscale/tailscale";       Role = "Zero-Config WireGuard Mesh" },
    @{ Slot = 47; Slug = "embassy-rs/embassy";        Role = "Async Embedded Rust Runtime" },
    @{ Slot = 48; Slug = "sigstore/cosign";           Role = "Cryptographic Artifact Signing" },
    @{ Slot = 49; Slug = "NixOS/nixpkgs";             Role = "Reproducible Content-Addressed Builds" },
    @{ Slot = 50; Slug = "nats-io/nats-server";       Role = "Distributed Edge Messaging Bus" },
    @{ Slot = 51; Slug = "caddyserver/caddy";         Role = "Zero-Trust Automatic TLS Proxy" },
    @{ Slot = 52; Slug = "prometheus/prometheus";     Role = "Local Time-Series Telemetry Engine" },
    @{ Slot = 53; Slug = "protocolbuffers/protobuf";  Role = "Deterministic Wire Serialization" },
    @{ Slot = 54; Slug = "git/git";                   Role = "Canonical Merkle DAG Engine (Robdoe #54)" }
)

$DecadNodes = @()
foreach ($Item in $DecadMenu) {
    $DecadNodes += Sync-And-HashDecadRepo -Slot $Item.Slot -Slug $Item.Slug -CapstoneRole $Item.Role
}

Write-Host "[2/3] Sealing 54-Repo Pentacontatetrad Robdoe Master Root..." -ForegroundColor Cyan
$AllLeaves = @($Prior44Seal.ToLower()) + ($DecadNodes | ForEach-Object { $_.merkle_root.ToLower() })
$PentacontatetradSeal = "0x" + (Get-MerkleRoot -Leaves $AllLeaves)

$Payload = [ordered]@{
    entity_designation              = "ELUA_PENTACONTATETRAD_54_ROBDOE_SOVEREIGN_MESH"
    mesh_cardinality                = 54
    robdoe_number_target            = 54
    timestamp_utc                   = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    prior_44_tetracontatetrad_seal  = $Prior44Seal
    decad_capstone_nodes            = $DecadNodes
    pentacontatetrad_54_master_seal = $PentacontatetradSeal
}

$OutFile = Join-Path $OracleRepo "SOVEREIGN_PENTACONTATETRAD_54_ROBDOE_MESH.json"
$JsonText = ($Payload | ConvertTo-Json -Depth 6) -replace "`r`n", $LF
[System.IO.File]::WriteAllText($OutFile, ($JsonText + $LF), $Utf8NoBom)

Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "|  SOVEREIGN 54-REPO PENTACONTATETRAD MESH :: ROBDOE'S 54 SEALED                 |" -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor Green
foreach ($N in $DecadNodes) {
    Write-Host ("| {0}. {1,-28} | {2,-12} | {3} paths" -f $N.slot, $N.slug, $N.head_oid.Substring(0,12), $N.indexed_paths)
}
Write-Host "+--------------------------------------------------------------------------------+" -ForegroundColor Green
Write-Host "| Prior 44-Repo Master Seal : $Prior44Seal"
Write-Host "| 54-REPO ROBDOE SEAL       : $PentacontatetradSeal"
Write-Host "+================================================================================+" -ForegroundColor Green

if ($AutoCommit) {
    git add Invoke-Pentacontatetrad54RobdoeSeal.ps1 SOVEREIGN_PENTACONTATETRAD_54_ROBDOE_MESH.json
    git commit -m "seal(pentacontatetrad-54): complete Robdoe's 54-repo sovereign mesh [$($PentacontatetradSeal.Substring(0,14))]"
    if ($AutoPush) {
        git push
    }
}

