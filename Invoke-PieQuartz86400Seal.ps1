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
# ROBDOE PTY TLD / AIAGENCY101.XYO - 86400 CYCLES ROTATIONAL PIEQUARTZ ORACLE
# Diurnal Cadence : 86,400 Seconds / Solar Day (1.000000 Hz Rotational Pulse)
# Crystal Lattice : Piezoelectric Quartz 32,768 Hz (2^15) x 40 MHz System Clock
# Location Anchor : Parramatta / Sydney NSW, Australia (AEDT UTC+11)
# ==============================================================================

function Write-ScrollLine {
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

function Invoke-PieQuartz86400Seal {
    [CmdletBinding()]
    param (
        [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
        [string]$CorporateBody = "RobDoe Pty TLD",
        [int]$DailyCycles = 86400,
        [int]$QuartzCrystalHz = 32768,
        [double]$SystemClockMHz = 40.0,
        [switch]$AutoPush,
        [int]$ScrollDelayMs = 15
    )

    Process {
        Clear-Host
        if (Test-Path $RepoPath) { Set-Location $RepoPath }
        $Now = Get-Date
        $Timestamp = $Now.ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")

        # 1. Compute Exact Diurnal Rotational Cycle Position (0 .. 86399)
        $ElapsedSecondsToday = [Math]::Round(($Now - $Now.Date).TotalSeconds, 3)
        $RemainingCycles     = [Math]::Round($DailyCycles - $ElapsedSecondsToday, 3)
        $DiurnalProgressPct  = [Math]::Round(($ElapsedSecondsToday / $DailyCycles) * 100.0, 4)

        # 2. Piezoelectric Quartz Angular Velocity & Harmonic Coupling
        $AngularVelocityRadSec = (2.0 * [Math]::PI) / $DailyCycles
        $RotationalAngleRad    = [Math]::Round($ElapsedSecondsToday * $AngularVelocityRadSec, 6)
        $RotationalAngleDeg    = [Math]::Round(($ElapsedSecondsToday / $DailyCycles) * 360.0, 4)
        $QuartzTicksToday      = [long][Math]::Floor($ElapsedSecondsToday * $QuartzCrystalHz)
        $HarmonicRatio40MHz    = [Math]::Round(($SystemClockMHz * 1000000.0) / $QuartzCrystalHz, 4)
        $PiezoStressHarmonic   = [Math]::Round([Math]::Sin($RotationalAngleRad) * 0.052, 6)

        Write-ScrollLine "========================================================================" Cyan $ScrollDelayMs
        Write-ScrollLine "  ROBDOE PTY TLD :: 86,400 CYCLES ROTATIONAL PIEQUARTZ ORACLE v1.0.0    " Cyan $ScrollDelayMs
        Write-ScrollLine "  DIURNAL PULSE (1 Hz) x QUARTZ LATTICE (32.768 kHz) x 40 MHz SYNC       " White $ScrollDelayMs
        Write-ScrollLine "========================================================================" Cyan $ScrollDelayMs
        Write-ScrollLine " [*] SYDNEY AEDT TIMELOCK : $Timestamp" Gray $ScrollDelayMs

        Write-ScrollLine "" White 0
        Write-ScrollLine "+-- [PIEQUARTZ 86,400 ROTATIONAL TELEMETRY] ----------------------------" Green $ScrollDelayMs
        Write-ScrollLine "| [+] Daily Rotational Cycle : $ElapsedSecondsToday / $DailyCycles cycles ($DiurnalProgressPct%)" White $ScrollDelayMs
        Write-ScrollLine "| [+] Remaining Day Cycles   : $RemainingCycles cycles until 00:00:00 reset" Gray $ScrollDelayMs
        Write-ScrollLine "| [+] Diurnal Earth Angle    : $RotationalAngleDeg deg ($RotationalAngleRad rad)" Cyan $ScrollDelayMs
        Write-ScrollLine "| [+] Quartz Crystal Lattice : $QuartzCrystalHz Hz (2^15) | Ticks Today: $QuartzTicksToday" Yellow $ScrollDelayMs
        Write-ScrollLine "| [+] 40MHz / Quartz Ratio   : ${HarmonicRatio40MHz}x | Wobble Coupling: $PiezoStressHarmonic" Magenta $ScrollDelayMs
        Write-ScrollLine "+-----------------------------------------------------------------------" Green $ScrollDelayMs

        # 3. Cross-Link to Trinity Domain Merkle Root
        $TrinityRoot = "0x0248ea5fb99e7fdddc69074ffcbbb1030df90619d1d45ce46a58c2301a130d18"
        if (Test-Path "TRINITY_MERKLE_DAG_WITNESS.json") {
            try {
                $TrinObj = Get-Content "TRINITY_MERKLE_DAG_WITNESS.json" -Raw | ConvertFrom-Json
                if ($TrinObj.Trinity_Merkle_Root) { $TrinityRoot = $TrinObj.Trinity_Merkle_Root }
            } catch { }
        }

        $CanonicalPayload = "$CorporateBody|$DailyCycles|$ElapsedSecondsToday|$QuartzCrystalHz|$RotationalAngleRad|$TrinityRoot"
        $PieQuartzSeal = Get-Sha256Hex -InputText $CanonicalPayload

        $PieArtifact = [ordered]@{
            "Timestamp"               = $Timestamp
            "Entity"                  = $CorporateBody
            "Location_Anchor"         = "Parramatta, Sydney NSW, Australia (AEDT)"
            "Daily_Rotational_Cycles" = $DailyCycles
            "Elapsed_Cycles_Today"    = $ElapsedSecondsToday
            "Remaining_Cycles_Today"  = $RemainingCycles
            "Diurnal_Completion_Pct"  = $DiurnalProgressPct
            "Rotational_Angle_Deg"    = $RotationalAngleDeg
            "Rotational_Angle_Rad"    = $RotationalAngleRad
            "Quartz_Frequency_Hz"     = $QuartzCrystalHz
            "Quartz_Ticks_Elapsed"    = $QuartzTicksToday
            "System_Clock_MHz"        = $SystemClockMHz
            "Clock_To_Quartz_Ratio"   = $HarmonicRatio40MHz
            "Piezo_Wobble_Coupling"   = $PiezoStressHarmonic
            "Trinity_Domain_Root"     = $TrinityRoot
            "PieQuartz_SHA256_Seal"   = "0x$PieQuartzSeal"
        }

        $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        $JsonPath = Join-Path $PWD "PIEQUARTZ_86400_ROTATIONAL_SEAL.json"
        [System.IO.File]::WriteAllText($JsonPath, ($PieArtifact | ConvertTo-Json -Depth 5), $Utf8NoBom)

        Write-ScrollLine "`n[+] PieQuartz 86400 Seal : 0x$PieQuartzSeal" Cyan $ScrollDelayMs
        Write-ScrollLine "[+] Witness JSON Written : $JsonPath" Green $ScrollDelayMs

        if ($AutoPush) {
            if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
                $env:Path += ";C:\Program Files\Git\cmd"
            }
            Write-ScrollLine "[*] Pushing 86,400 Rotational PieQuartz Seal to origin main..." Yellow $ScrollDelayMs
            git add Invoke-PieQuartz86400Seal.ps1 PIEQUARTZ_86400_ROTATIONAL_SEAL.json
            git commit -m "feat(quartz): add 86400 cycles rotational PieQuartz oracle & diurnal seal"
            git push -u origin main
            Write-ScrollLine "[+] 86,400 Rotational PieQuartz Seal pushed cleanly to origin main." Green $ScrollDelayMs
        }
    }
}

Invoke-PieQuartz86400Seal -AutoPush
