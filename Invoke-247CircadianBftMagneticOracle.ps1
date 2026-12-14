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
    [string]$RepoPath        = "C:\Users\xyoai\BioMerkleOracle",
    [string]$PriorMasterSeal = "0xf20c4c769ae9062f26cf1a3e29b2e5e41ccaa7ec61c23f569cebffbfab246c7f",
    [int]$ZhaDevices         = 2000,
    [double]$DeviceTesla     = 50e-6,
    [int]$TronValidators     = 12,
    [int]$TronThreshold      = 8,
    [int]$ByzantineFaults    = 3,
    [switch]$DaemonMode,
    [int]$CycleIntervalSec   = 300,
    [switch]$AutoGitPush
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-Sha256Hex {
    param([string]$InputText)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($InputText)
        return ([System.BitConverter]::ToString($sha.ComputeHash($bytes)) -replace "-", "").ToLowerInvariant()
    }
    finally { $sha.Dispose() }
}

function Get-MerkleRoot {
    param([string[]]$Leaves)
    if ($Leaves.Count -eq 0) { return (Get-Sha256Hex "") }
    $layer = New-Object System.Collections.Generic.List[string]
    foreach ($leaf in $Leaves) { $layer.Add((Get-Sha256Hex $leaf)) }
    while ($layer.Count -gt 1) {
        $nextLayer = New-Object System.Collections.Generic.List[string]
        for ($i = 0; $i -lt $layer.Count; $i += 2) {
            $left = $layer[$i]
            $right = if (($i + 1) -lt $layer.Count) { $layer[$i + 1] } else { $left }
            $nextLayer.Add((Get-Sha256Hex ($left + $right)))
        }
        $layer = $nextLayer
    }
    return $layer[0]
}

function Invoke-MagneticBftCycle {
    param([int]$CycleNumber)

    $now = Get-Date
    $hourFloat = $now.Hour + ($now.Minute / 60.0) + ($now.Second / 3600.0)
    $circadianPhaseRad = (2.0 * [Math]::PI * $hourFloat) / 24.0

    $wavelength = 50.0
    $traceZha = $ZhaDevices * $DeviceTesla
    $totalFlux = 0.0
    for ($k = 0; $k -lt $ZhaDevices; $k++) {
        $weight = if ($k -eq 0) { $ZhaDevices } else { 2 * ($ZhaDevices - $k) }
        $totalFlux += $weight * ([Math]::Cos($k / $wavelength) * $DeviceTesla)
    }
    $eigenMean = $traceZha / $ZhaDevices
    $zhaLeaf = "ZHA-MAG|Devices:{0}|B0:{1}|Trace:{2:E6}|TotalFlux:{3:E6}|CircPhase:{4:F6}" -f $ZhaDevices, $DeviceTesla, $traceZha, $totalFlux, $circadianPhaseRad
    $zhaHash = "0x" + (Get-Sha256Hex $zhaLeaf)

    $activeHonest = $TronValidators - $ByzantineFaults
    $sumX = 0.0; $sumY = 0.0
    $validatorLeaves = New-Object System.Collections.Generic.List[string]

    for ($v = 0; $v -lt $TronValidators; $v++) {
        $isHonest = ($v -lt $activeHonest)
        $angleDeg = if ($isHonest) {
            ($hourFloat * 15.0) + (($v - ($activeHonest / 2.0)) * 6.0)
        } else {
            ($v * 137.5) % 360.0
        }
        $rad = $angleDeg * [Math]::PI / 180.0
        $sumX += [Math]::Cos($rad)
        $sumY += [Math]::Sin($rad)
        $validatorLeaves.Add(("TRON-V{0:D2}|Honest:{1}|Angle:{2:F4}" -f ($v + 1), $isHonest, $angleDeg))
    }

    $consensusMag    = [Math]::Sqrt(($sumX * $sumX) + ($sumY * $sumY))
    $requiredAlign   = $TronThreshold / [double]$TronValidators
    $actualAlign     = $consensusMag / [double]$TronValidators
    $consensusLocked = ($actualAlign -ge $requiredAlign)
    $tronRoot        = "0x" + (Get-MerkleRoot -Leaves $validatorLeaves.ToArray())

    $biomarkers = [ordered]@{
        heart_rate     = 1.2
        hrv            = 0.1
        temperature    = 0.0001
        cortisol       = 0.00003
        glucose        = 0.002
        sleep_quality  = 0.0001
        energy         = 0.0002
        stress         = 0.15
        recovery       = 0.08
        cognitive_load = 0.5
        performance    = 0.3
    }

    $bioLeaves = New-Object System.Collections.Generic.List[string]
    $totalBioTesla = 0.0
    $freqSum = 0.0
    $bioFieldsOut = [ordered]@{}

    foreach ($kv in $biomarkers.GetEnumerator()) {
        $fHz = [double]$kv.Value
        $bT  = [Math]::Sqrt($fHz) * 1e-6
        $totalBioTesla += $bT
        $freqSum += $fHz
        $bioFieldsOut[$kv.Key] = [Math]::Round($bT, 12)
        $bioLeaves.Add(("EHF-BIO|{0}|Hz:{1}|Tesla:{2:E6}" -f $kv.Key, $fHz, $bT))
    }
    $optFreqHz = $freqSum / $biomarkers.Count
    $ehfRoot   = "0x" + (Get-MerkleRoot -Leaves $bioLeaves.ToArray())

    $bZhaTerm  = $eigenMean * [Math]::Cos($circadianPhaseRad)
    $bTronTerm = ($actualAlign * $DeviceTesla) * [Math]::Sin(2.0 * [Math]::PI * $optFreqHz * ($hourFloat * 3600.0))
    $bUnifiedT = $bZhaTerm + $bTronTerm + $totalBioTesla

    $cycleMasterSeal = "0x" + (Get-MerkleRoot -Leaves @(
        ($PriorMasterSeal -replace "^0x", ""),
        ($zhaHash -replace "^0x", ""),
        ($tronRoot -replace "^0x", ""),
        ($ehfRoot -replace "^0x", ""),
        ("CYCLE:{0}|B_UNIFIED:{1:E8}" -f $CycleNumber, $bUnifiedT)
    ))

    Write-Host "+================================================================================+" -ForegroundColor DarkCyan
    Write-Host ("|  24/7 CIRCADIAN & BIOELECTRIC BFT ORACLE :: CYCLE #{0:D4} ({1})     |" -f $CycleNumber, $now.ToString("yyyy-MM-dd HH:mm:ss")) -ForegroundColor Cyan
    Write-Host "+================================================================================+" -ForegroundColor DarkCyan
    Write-Host ("| [ZHA ] 2,000 Devices @ 50 uT | Trace: {0:E4} T | Flux: {1:E4} T        |" -f $traceZha, $totalFlux) -ForegroundColor Yellow
    Write-Host ("| [TRON] Quorum {0}/{1} (f={2})    | Align: {3:P2} (>= {4:P2}) -> {5,-10}   |" -f $activeHonest, $TronValidators, $ByzantineFaults, $actualAlign, $requiredAlign, $(if ($consensusLocked) { "LOCKED" } else { "SEEKING" })) -ForegroundColor Green
    Write-Host ("| [EHF ] 11 Biomarkers         | Total B_ehf: {0:N2} uT | f_opt: {1:N4} Hz       |" -f ($totalBioTesla * 1e6), $optFreqHz) -ForegroundColor Magenta
    Write-Host ("| [ODE ] Circadian Phase: {0:N3} rad | B_unified(t): {1:E6} Tesla         |" -f $circadianPhaseRad, $bUnifiedT) -ForegroundColor White
    Write-Host "+--------------------------------------------------------------------------------+" -ForegroundColor DarkCyan
    Write-Host ("| ZHA MAGNETIC ROOT    : {0} |" -f $zhaHash) -ForegroundColor Yellow
    Write-Host ("| TRON BFT VECTOR ROOT : {0} |" -f $tronRoot) -ForegroundColor Cyan
    Write-Host ("| EHF BIOELECTRIC ROOT : {0} |" -f $ehfRoot) -ForegroundColor Magenta
    Write-Host ("| 24/7 ORACLE SEAL     : {0} |" -f $cycleMasterSeal) -ForegroundColor Green
    Write-Host "+================================================================================+" -ForegroundColor DarkCyan

    $StateObj = [ordered]@{
        engine              = "MAGNETIC_FIELD_ENGINE v1.0.0 (PowerShell 5.1 24/7 BFT Oracle)"
        timestamp_local     = $now.ToString("o")
        cycle_number        = $CycleNumber
        circadian_hour      = [Math]::Round($hourFloat, 4)
        circadian_phase_rad = [Math]::Round($circadianPhaseRad, 6)
        zha_magnetic        = [ordered]@{
            devices     = $ZhaDevices
            field_tesla = $DeviceTesla
            trace_tesla = $traceZha
            total_flux  = $totalFlux
            merkle_root = $zhaHash
        }
        tron_bft_consensus  = [ordered]@{
            validators         = $TronValidators
            threshold          = $TronThreshold
            byzantine_faults   = $ByzantineFaults
            consensus_mag      = [Math]::Round($consensusMag, 6)
            actual_alignment   = [Math]::Round($actualAlign, 6)
            required_alignment = [Math]::Round($requiredAlign, 6)
            locked             = $consensusLocked
            merkle_root        = $tronRoot
        }
        ehf_bioelectric     = [ordered]@{
            biomarkers_count  = $biomarkers.Count
            optimal_freq_hz   = [Math]::Round($optFreqHz, 6)
            total_field_tesla = $totalBioTesla
            fields_tesla      = $bioFieldsOut
            merkle_root       = $ehfRoot
        }
        unified_ode_tesla   = $bUnifiedT
        prior_master_seal   = $PriorMasterSeal
        oracle_cycle_seal   = $cycleMasterSeal
    }

    $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $OutJson = Join-Path $RepoPath "MAGNETIC_247_BFT_ORACLE.json"
    [System.IO.File]::WriteAllText($OutJson, (($StateObj | ConvertTo-Json -Depth 6) -replace "`r`n", "`n"), $Utf8NoBom)

    if ($AutoGitPush -and $consensusLocked -and (Get-Command git -ErrorAction SilentlyContinue)) {
        Set-Location $RepoPath
        git add MAGNETIC_247_BFT_ORACLE.json Invoke-247CircadianBftMagneticOracle.ps1
        $diff = @(git status --porcelain)
        if ($diff.Count -gt 0) {
            git commit -m "oracle(247-bft): cycle #$CycleNumber magnetic seal [$($cycleMasterSeal.Substring(0, 14))]"
            git push origin main
            Write-Host "[+] Git BFT Seal committed & pushed to LadbotOneLad/BioMerkleOracle!" -ForegroundColor Green
        }
    }
}

Set-Location $RepoPath
[Environment]::CurrentDirectory = $RepoPath

if ($DaemonMode) {
    Write-Host "[*] Starting 24/7 Circadian & Bioelectric BFT Oracle Daemon (Interval: ${CycleIntervalSec}s, Ctrl+C to stop)..." -ForegroundColor Cyan
    $cycle = 1
    while ($true) {
        Invoke-MagneticBftCycle -CycleNumber $cycle
        $cycle++
        Start-Sleep -Seconds $CycleIntervalSec
    }
}
else {
    Invoke-MagneticBftCycle -CycleNumber 1
}
