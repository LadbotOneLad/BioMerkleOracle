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
    [string]$OracleRepo = "C:\Users\xyoai\BioMerkleOracle",
    [double]$HrvScore = 82.0,
    [double]$StressScore = 22.0,
    [double]$SleepScore = 88.0,
    [double]$EnergyScore = 80.0,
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

# 1. Resolve Local Circadian Phase & Cognitive State
$NowLocal = Get-Date
$Hour = $NowLocal.Hour
if ($Hour -ge 22 -or $Hour -lt 2) {
    $Phase = "deep_sleep"; $State = "recovery"; $FreqHz = 2.0; $Band = "Delta (0.5-4 Hz)"
} elseif ($Hour -lt 6) {
    $Phase = "light_sleep"; $State = "sleep"; $FreqHz = 1.0; $Band = "Delta (0.5-4 Hz)"
} elseif ($Hour -lt 7) {
    $Phase = "wake_up"; $State = "relaxed"; $FreqHz = 10.0; $Band = "Alpha (8-12 Hz)"
} elseif ($Hour -lt 9) {
    $Phase = "morning_peak"; $State = "peak_focus"; $FreqHz = 10.0; $Band = "Alpha-Beta (10 Hz)"
} elseif ($Hour -lt 12) {
    $Phase = "focus_window"; $State = "deep_work"; $FreqHz = 6.0; $Band = "Theta (4-8 Hz)"
} elseif ($Hour -lt 15) {
    $Phase = "post_lunch_dip"; $State = "relaxed"; $FreqHz = 10.0; $Band = "Alpha (8-12 Hz)"
} elseif ($Hour -lt 17) {
    $Phase = "afternoon_peak"; $State = "creative"; $FreqHz = 20.0; $Band = "Beta-Gamma (20 Hz)"
} else {
    $Phase = "evening_wind"; $State = "recovery"; $FreqHz = 2.0; $Band = "Delta (0.5-4 Hz)"
}

# 2. Compute EHF Performance Score & TRON/BFT Grid Sync
$PerformanceScore = [Math]::Round(($HrvScore + (100.0 - $StressScore) + $SleepScore + $EnergyScore) / 4.0, 2)

$GridSyncPct = 78.08
$BftFile = Join-Path $OracleRepo "BFT_GIT_ORACLE_STATE.json"
if (Test-Path -LiteralPath $BftFile) {
    $BftJson = Get-Content -LiteralPath $BftFile -Raw | ConvertFrom-Json
    if ($BftJson.bft_consensus.total_validators -gt 0) {
        $GridSyncPct = [Math]::Round(($BftJson.bft_consensus.active_votes / $BftJson.bft_consensus.total_validators) * 100.0, 2)
    }
}

$DecisionReadiness = [Math]::Round(($PerformanceScore + $GridSyncPct) / 2.0, 2)
$ReadinessLevel = if ($DecisionReadiness -ge 90) { "CRITICAL_READY" } elseif ($DecisionReadiness -ge 75) { "READY" } elseif ($DecisionReadiness -ge 60) { "CAUTION" } else { "NOT_READY" }

# 3. Load Upstream Chon72 & Wushu Seals
$Chon72Seal = "0x0000000000000000000000000000000000000000000000000000000000000000"
if (Test-Path -LiteralPath ".\SOVEREIGN_CHON72_ELUA_ENTITY_MESH.json") {
    $CJson = Get-Content -LiteralPath ".\SOVEREIGN_CHON72_ELUA_ENTITY_MESH.json" -Raw | ConvertFrom-Json
    if ($CJson.PSObject.Properties["chon72_elua_master_seal"]) { $Chon72Seal = $CJson.chon72_elua_master_seal }
}

$WushuSeal = "0x0000000000000000000000000000000000000000000000000000000000000000"
if (Test-Path -LiteralPath ".\WUSHU_DELTA_020GHZ_ZMACH_SEAL.json") {
    $WJson = Get-Content -LiteralPath ".\WUSHU_DELTA_020GHZ_ZMACH_SEAL.json" -Raw | ConvertFrom-Json
    if ($WJson.PSObject.Properties["wushu_alignment_seal"]) { $WushuSeal = $WJson.wushu_alignment_seal }
}

$EhfSeal = "0x" + (Get-Sha256Hex -Bytes ([System.Text.Encoding]::UTF8.GetBytes("$Chon72Seal|$WushuSeal|$Phase|$FreqHz|$PerformanceScore|$DecisionReadiness")))

$Recommendations = @(
    "Delta Recovery Alignment ($FreqHz Hz): Transition toward 22:00 Deep Sleep window for parasympathetic restoration",
    "Wushu 6-BPM Cadence: 4-7-8 / Dan-Tian slow breathing to hold HRV > 80 ms",
    "Decision Window ($ReadinessLevel - $DecisionReadiness%): Execute automated BFT sealing; defer high-risk manual overrides until Morning Peak (07:00-09:00)"
)

$Payload = [ordered]@{
    schema                  = "EHF_TRON_CIRCADIAN_ALIGNMENT_v1.0.0"
    timestamp_local         = $NowLocal.ToString("yyyy-MM-ddTHH:mm:sszzz")
    timestamp_utc           = $NowLocal.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    circadian_phase         = $Phase
    cognitive_state         = $State
    optimal_frequency_hz    = $FreqHz
    frequency_band          = $Band
    biomarkers              = [ordered]@{
        hrv_score           = $HrvScore
        stress_score        = $StressScore
        sleep_score         = $SleepScore
        energy_score        = $EnergyScore
        performance_score   = $PerformanceScore
    }
    ehf_tron_alignment      = [ordered]@{
        human_performance   = $PerformanceScore
        tron_grid_sync_pct  = $GridSyncPct
        decision_readiness  = $DecisionReadiness
        readiness_level     = $ReadinessLevel
    }
    upstream_anchors        = [ordered]@{
        chon72_elua_seal    = $Chon72Seal
        wushu_020ghz_seal   = $WushuSeal
    }
    recommendations         = $Recommendations
    ehf_alignment_seal      = $EhfSeal
}

$OutFile = Join-Path $OracleRepo "EHF_TRON_ALIGNMENT_STATE.json"
$JsonText = ($Payload | ConvertTo-Json -Depth 6) -replace "`r`n", $LF
[System.IO.File]::WriteAllText($OutFile, ($JsonText + $LF), $Utf8NoBom)

Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "|  EHF (EFFICIENT HUMAN FREQUENCY) v1.0.0 :: TRON & CHON72 ALIGNED               |" -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "| Circadian Phase   : $Phase ($($NowLocal.ToString('HH:mm')) local)"
Write-Host "| Cognitive State   : $State @ $FreqHz Hz [$Band]"
Write-Host "| Human Performance : $PerformanceScore% | TRON Grid Sync: $GridSyncPct%"
Write-Host "| Decision Window   : $ReadinessLevel ($DecisionReadiness%)"
Write-Host "| EHF ALIGNMENT SEAL: $EhfSeal"
Write-Host "+================================================================================+" -ForegroundColor Green

if ($AutoCommit) {
    git add EHF_INTEGRATION_GUIDE.md Invoke-EhfTronAlignmentOracle.ps1 EHF_TRON_ALIGNMENT_STATE.json
git commit -m "feat(ehf-v1.0.0): align EHF circadian & TRON readiness with Chon72/Wushu [$($EhfSeal.Substring(0,14))]"
if ($AutoPush) {
git push origin main
}
}

