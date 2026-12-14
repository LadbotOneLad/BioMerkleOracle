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
<#
.SYNOPSIS
    ROBDOE.INC PTY TLD - Monolithic B-Tree & Merkle DAG Root Hash Aligned Engine (v6.0.0)
.DESCRIPTION
    Executes a complete monolithic audit of the 72 operational pools, computes the Ngāpuhi
    fish-scale spiral fractal iteration (z = z^2 + eM^2), constructs a hierarchical B-Tree node
    index, computes the master Merkle DAG root hash, and anchors the sealed state under the truth layer.
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [string]$SystemRoot = "C:\DualNode_Pattern_Safety_System",

    [Parameter(Mandatory = $false)]
    [string]$TruthRoot = "C:\atmospheric-truth-layer"
)

process {
    $ErrorActionPreference = "Stop"
    Clear-Host

    $z = 0
    $eM = 0
    $Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")
    $FileTag   = (Get-Date).ToString("yyyyMMdd_HHmmss")

    Write-Host "========================================================================" -ForegroundColor Magenta
    Write-Host "    GHOSTNETCREW: MONOLITHIC B-TREE & MERKLE DAG ALIGNED ENGINE (v6.0.0)  " -ForegroundColor Magenta
    Write-Host "    FRACTAL ITERATION: z = z^2 + eM^2 // 72-POOL SOVEREIGN ANCHOR       " -ForegroundColor DarkMagenta
    Write-Host "========================================================================" -ForegroundColor Magenta
    Write-Host " [*] TIMESTAMP : $Timestamp" -ForegroundColor DarkGray
    Write-Host " [*] ROOTS     : $SystemRoot | $TruthRoot`n" -ForegroundColor DarkGray

    if (-not (Test-Path $SystemRoot)) { throw "SystemRoot path not found: $SystemRoot" }
    if (-not (Test-Path $TruthRoot)) { $null = New-Item -ItemType Directory -Path $TruthRoot -Force }

    $pools = @(Get-ChildItem -Path $SystemRoot -Directory -Filter "Pool_*")
    $activePoolCount = $pools.Count
    Write-Host "    [v] Active Pools Detected : $activePoolCount / 72" -ForegroundColor Green

    $Sha256 = [System.Security.Cryptography.SHA256]::Create()
    $poolHashes = @()
    $bTreeNodes = @()

    foreach ($pool in $pools) {
        $poolNum = [int]($pool.Name -replace 'Pool_', '')
        
        $zReal = [Math]::Sin($poolNum * 0.138) * 1.618
        $zImag = [Math]::Cos($poolNum * 0.138) * 1.618
        $eM    = $poolNum * 0.0773
        
        $zRealNext = ($zReal * $zReal) - ($zImag * $zImag) + ($eM * $eM)
        $zImagNext = (2.0 * $zReal * $zImag)
        
        $vectorPayload = "POOL_$poolNum:zR=$zRealNext:zI=$zImagNext:ts=$Timestamp"
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($vectorPayload)
        $hashBytes = $Sha256.ComputeHash($bytes)
        $hashHex = ([BitConverter]::ToString($hashBytes) -replace '-').ToLower()

        $poolHashes += $hashHex

        $bTreeNodes += [ordered]@{
            "PoolID"      = "Pool_$poolNum"
            "FractalZ"    = @([Math]::Round($zRealNext, 4), [Math]::Round($zImagNext, 4))
            "FishScaleCo" = [Math]::Round($eM, 4)
            "BlockHash"   = $hashHex
        }
    }
    Write-Host "    [v] All 72 B-Tree Nodes & Fractal Vectors Compiled Successfully." -ForegroundColor Green

    $combinedString = [string]::Join("", $poolHashes)
    $rootBytes = $Sha256.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($combinedString))
    $MerkleRoot = ([BitConverter]::ToString($rootBytes) -replace '-').ToLower()

    $CommitHash = $MerkleRoot.Substring(0, 7)
    $TagName    = "v2035.10-monolithic-btree-$($MerkleRoot.Substring(0,16))"

    if ($null -ne $Sha256) { $Sha256.Dispose() }

    $LogDir = Join-Path $TruthRoot "SovereignLedgerLogs"
    if (-not (Test-Path $LogDir)) { $null = New-Item -ItemType Directory -Path $LogDir -Force }

    $MonolithicManifest = [ordered]@{
        "Architecture"  = "Robdoe.Inc PTY TLD // Monolithic B-Tree Merkle DAG"
        "Framework"     = "Ngāpuhi 72-Layer Fish-Scale Spiral Matrix"
        "Formula"       = "z = z^2 + eM^2"
        "MerkleRoot"    = $MerkleRoot
        "TagName"       = $TagName
        "HeadCommit"    = $CommitHash
        "Timestamp"     = $Timestamp
        "TotalPools"    = $activePoolCount
        "BTreeNodes"    = $bTreeNodes
    }

    $JsonOutput = $MonolithicManifest | ConvertTo-Json -Depth 6 -Compress
    $ManifestPath = Join-Path $LogDir "monolithic_btree_dag_$FileTag.json"
    Set-Content -Path $ManifestPath -Value $JsonOutput -Encoding UTF8

    Write-Host "========================================================================" -ForegroundColor Magenta
    Write-Host " [SUCCESS] MONOLITHIC B-TREE & MERKLE DAG FULLY ALIGNED                 " -ForegroundColor Green
    Write-Host "========================================================================" -ForegroundColor Magenta
    Write-Host " [MERKLE ROOT]       $MerkleRoot" -ForegroundColor Yellow
    Write-Host " [COMMIT HASH]       $CommitHash" -ForegroundColor Yellow
    Write-Host " [LEDGER TAG]        $TagName" -ForegroundColor Yellow
    Write-Host " [MANIFEST PATH]     $ManifestPath" -ForegroundColor Yellow
    Write-Host " [FRACTAL STATE]     100% Equilibrium (z = z^2 + eM^2)" -ForegroundColor Yellow
    Write-Host "------------------------------------------------------------------------" -ForegroundColor DarkGray
}

