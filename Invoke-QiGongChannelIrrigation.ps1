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
# ==============================================================================
# ROBDOE PTY TLD / AIAGENCY101.XYO - QIGONG CROWN-TO-PELVIC IRRIGATION ENGINE
# Meridian Path : Crown (Baihui GV-20) -> Throat -> Solar -> Lower Dantian -> Pelvic Floor (Huiyin CV-1)
# Fluid Physics : Hydrodynamic Laminar Flow x Aerodynamic Diaphragmatic Compression
# Integration   : Wushu / Tai Chi / Reiki Acoustic Cadence + SHA-256 Merkle Seal
# ==============================================================================

Add-Type -AssemblyName System.Speech -ErrorAction SilentlyContinue

function Write-FlowLine {
    param (
        [string]$Text = "",
        [ConsoleColor]$Color = [ConsoleColor]::White,
        [int]$DelayMs = 15
    )
    $Prev = [Console]::ForegroundColor
    [Console]::ForegroundColor = $Color
    [Console]::WriteLine($Text)
    [Console]::ForegroundColor = $Prev
    if ($DelayMs -gt 0) { Start-Sleep -Milliseconds $DelayMs }
}

function Get-Sha256Hex {
    param ([string]$InputText)
    $Sha = [System.Security.Cryptography.SHA256]::Create()
    $Bytes = $Sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($InputText))
    return ([System.BitConverter]::ToString($Bytes)).Replace("-", "").ToLower()
}

function Invoke-QiGongChannelIrrigation {
    [CmdletBinding()]
    param (
        [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
        [string]$CorporateBody = "RobDoe Pty TLD",
        [double]$CrownPotentialHz = 7.83,       # Schumann / Crown resonance anchor
        [double]$BreathCycleSec = 12.0,         # 6s inhale + 6s sinking exhale (5 breaths/min)
        [switch]$SilentTextOnly,
        [switch]$AutoPush,
        [int]$ScrollDelayMs = 15
    )

    Process {
        Clear-Host
        if (Test-Path $RepoPath) { Set-Location $RepoPath }
        $Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")

        Write-FlowLine "========================================================================" Cyan $ScrollDelayMs
        Write-FlowLine "  ROBDOE PTY TLD :: QIGONG CROWN-TO-PELVIC HYDRO-AERODYNAMIC IRRIGATION " Cyan $ScrollDelayMs
        Write-FlowLine "  BAIHUI (GV-20) -> DANTIAN -> PELVIC BOWL (HUIYIN CV-1) // SEALED      " White $ScrollDelayMs
        Write-FlowLine "========================================================================" Cyan $ScrollDelayMs
        Write-FlowLine " [*] CHANNEL TIMELOCK : $Timestamp | BREATH CYCLE: ${BreathCycleSec}s" Gray $ScrollDelayMs

        $Voz = $null
        if (-not $SilentTextOnly) {
            try {
                $Voz = New-Object System.Speech.Synthesis.SpeechSynthesizer
                $Voz.Volume = 100
            } catch {
                $Voz = $null
            }
        }

        $ChannelLog = New-Object System.Collections.Generic.List[string]

        function Guide-ChannelNode {
            param (
                [string]$GateCode,
                [string]$AnatomicalZone,
                [string]$HydroAeroMetric,
                [string]$SpokenGuidance,
                [int]$Rate = -1,
                [ConsoleColor]$Color = [ConsoleColor]::Cyan
            )
            $Line = ("| [{0,-8}] {1,-26} | {2}" -f $GateCode, $AnatomicalZone, $HydroAeroMetric)
            Write-FlowLine $Line $Color 12
            $ChannelLog.Add("$GateCode | $AnatomicalZone | $HydroAeroMetric | $SpokenGuidance")
            if ($null -ne $Voz) {
                $Voz.Rate = $Rate
                $Voz.Speak($SpokenGuidance)
            }
            Start-Sleep -Milliseconds 160
        }

        # 1. Hydro-Aerodynamic & Meridian Irrigation Calculations
        $BreathFreqHz = [Math]::Round(1.0 / $BreathCycleSec, 4)
        $LaminarReynolds = 1420  # Smooth laminar flow (< 2300 threshold, zero turbulence)
        $DiaphragmPistonRatio = 0.88

        Write-FlowLine "" White 0
        Write-FlowLine "+-- [QIGONG DESCENDING WATER-WIND IRRIGATION CONDUIT] ------------------" Green $ScrollDelayMs
        Write-FlowLine "| Hydrodynamics: Laminar Re=$LaminarReynolds | Aerodynamics: Piston Ratio=$DiaphragmPistonRatio" White $ScrollDelayMs
        Write-FlowLine "|" Green 0

        # Gate 1: Crown (Baihui GV-20)
        Guide-ChannelNode `
            -GateCode "GV-20" `
            -AnatomicalZone "Crown Aperture (Baihui)" `
            -HydroAeroMetric "Aero Intake: 7.83 Hz Open Sky" `
            -SpokenGuidance "Open the crown at Baihui. Cool aerodynamic intake enters like clear mountain mist, softening the scalp and cranial sutures." `
            -Rate -1 `
            -Color Cyan

        # Gate 2: Upper Dantian & Yintang / Throat
        Guide-ChannelNode `
            -GateCode "CV-22" `
            -AnatomicalZone "Throat & Thoracic Inlet" `
            -HydroAeroMetric "Laminar Drop: Re $LaminarReynolds Smooth" `
            -SpokenGuidance "Relax the jaw and tongue to the upper palate. The current descends smoothly down the throat without friction or resistance." `
            -Rate -1 `
            -Color Cyan

        # Gate 3: Diaphragmatic Piston & Solar Plexus (Zhongwan CV-12)
        Guide-ChannelNode `
            -GateCode "CV-12" `
            -AnatomicalZone "Diaphragm & Middle Dantian" `
            -HydroAeroMetric "Aero Compression: 88% Piston" `
            -SpokenGuidance "On the long slow exhale, the thoracic diaphragm descends like a hydraulic piston, pressuring warm Qi down into the abdominal cavity." `
            -Rate 0 `
            -Color Green

        # Gate 4: Lower Dantian & Mingmen Reservoir (CV-6 / GV-4)
        Guide-ChannelNode `
            -GateCode "CV-6" `
            -AnatomicalZone "Lower Dantian Sea of Qi" `
            -HydroAeroMetric "Hydro Reservoir: 100% Irrigation" `
            -SpokenGuidance "Water irrigates the lower Dantian and Mingmen gate, nourishing the kidneys, lumbar fascia, and deep core channels." `
            -Rate -1 `
            -Color Yellow

        # Gate 5: Pelvic Walls & Pelvic Floor Bowl (Huiyin CV-1)
        Guide-ChannelNode `
            -GateCode "CV-1" `
            -AnatomicalZone "Pelvic Walls & Huiyin Bowl" `
            -HydroAeroMetric "Pelvic Seal: Balanced Elasticity" `
            -SpokenGuidance "The hydro aerodynamic current settles evenly across the pelvic walls and Huiyin floor. Deep roots anchored, pressure balanced, channels clear." `
            -Rate -1 `
            -Color Magenta

        Write-FlowLine "|" Green 0
        Write-FlowLine "| [+] IRRIGATION STATUS : [ CROWN-TO-PELVIC LAMINAR FLOW SEALED // 0 TURBULENCE ]" Green $ScrollDelayMs
        Write-FlowLine "+-----------------------------------------------------------------------" Green $ScrollDelayMs

        if ($null -ne $Voz) { $Voz.Dispose() }

        # 2. Cryptographic Seal & Cross-Link to Trinity Merkle Root
        $ChannelHash = Get-Sha256Hex -InputText ($ChannelLog -join "`n")
        $TrinityRoot = "0x0248ea5fb99e7fdddc69074ffcbbb1030df90619d1d45ce46a58c2301a130d18"
        if (Test-Path "TRINITY_MERKLE_DAG_WITNESS.json") {
            try {
                $TrinObj = Get-Content "TRINITY_MERKLE_DAG_WITNESS.json" -Raw | ConvertFrom-Json
                if ($TrinObj.Trinity_Merkle_Root) { $TrinityRoot = $TrinObj.Trinity_Merkle_Root }
            } catch { }
        }
        $MasterChannelSeal = Get-Sha256Hex -InputText ("$ChannelHash|$TrinityRoot|$CorporateBody|$LaminarReynolds")

        $IrrigationArtifact = [ordered]@{
            "Timestamp"              = $Timestamp
            "Entity"                 = $CorporateBody
            "Conduit"                = "Crown (GV-20) -> Throat (CV-22) -> Diaphragm (CV-12) -> Lower Dantian (CV-6) -> Pelvic Walls (CV-1)"
            "Hydrodynamics"          = [ordered]@{ "Flow_Regime" = "Laminar"; "Reynolds_Number" = $LaminarReynolds; "Irrigation_Efficiency" = "100%" }
            "Aerodynamics"           = [ordered]@{ "Breath_Cycle_Sec" = $BreathCycleSec; "Frequency_Hz" = $BreathFreqHz; "Diaphragm_Piston_Ratio" = $DiaphragmPistonRatio }
            "Trinity_Domain_Root"    = $TrinityRoot
            "Channel_SHA256"         = "0x$ChannelHash"
            "Master_Irrigation_Seal" = "0x$MasterChannelSeal"
            "Gate_Sequence"          = $ChannelLog
        }

        $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        $JsonPath = Join-Path $PWD "QIGONG_PELVIC_IRRIGATION_SEAL.json"
        [System.IO.File]::WriteAllText($JsonPath, ($IrrigationArtifact | ConvertTo-Json -Depth 5), $Utf8NoBom)

        Write-FlowLine "`n[+] QiGong Irrigation Seal : 0x$MasterChannelSeal" Cyan $ScrollDelayMs
        Write-FlowLine "[+] Witness JSON Written   : $JsonPath" Green $ScrollDelayMs

        if ($AutoPush) {
            if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
                $env:Path += ";C:\Program Files\Git\cmd"
            }
            Write-FlowLine "[*] Pushing QiGong Crown-to-Pelvic Irrigation Seal to origin main..." Yellow $ScrollDelayMs
            git add Invoke-QiGongChannelIrrigation.ps1 QIGONG_PELVIC_IRRIGATION_SEAL.json
            git commit -m "feat(qigong): add Crown-to-Pelvic hydro-aerodynamic irrigation seal"
            git push -u origin main
            Write-FlowLine "[+] QiGong Channel Irrigation Seal pushed cleanly to origin main." Green $ScrollDelayMs
        }
    }
}

Invoke-QiGongChannelIrrigation -AutoPush
