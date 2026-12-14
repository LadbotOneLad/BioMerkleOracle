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
# ROBDOE PTY TLD / AIAGENCY101.XYO - 14-CHAKRA BIOELECTRIC MAGNITUDE VORTEX v2.2
# Circuit   : 14 Color-Coded Chakra Roothashes (Stellar Gateway -> Earth Star)
# Alignment : Bioelectric Potential (mV) x Biomagnetic Flux (pT) x 50 uT Grid
# Policy    : Zero-Red-Error PS 5.1 // Graceful Mic Fallback // Clean Git Push
# ==============================================================================

Add-Type -AssemblyName System.Speech -ErrorAction SilentlyContinue

function Write-ChakraLine {
    param ([string]$Text = "", [ConsoleColor]$Color = [ConsoleColor]::White, [int]$DelayMs = 12)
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

function Invoke-VoiceHydroDamVortex {
    [CmdletBinding()]
    param (
        [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
        [string]$CorporateBody = "RobDoe Pty TLD",
        [double]$GeoMagneticFluxUt = 50.0,
        [int]$ListenTimeoutSec = 6,
        [int]$WheelRevolutions = 4,
        [switch]$AutoPush,
        [int]$ScrollDelayMs = 12
    )

    Process {
        Clear-Host
        if (Test-Path $RepoPath) { Set-Location $RepoPath }
        $Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")

        Write-ChakraLine "========================================================================" Magenta $ScrollDelayMs
        Write-ChakraLine "  ROBDOE PTY TLD :: 14-CHAKRA BIOELECTRIC MAGNITUDE ALIGNMENT v2.2.0    " Magenta $ScrollDelayMs
        Write-ChakraLine "  MEMBRANE POTENTIAL (mV) x BIOMAGNETIC FLUX (pT) x 50 uT EARTH GRID    " Cyan $ScrollDelayMs
        Write-ChakraLine "========================================================================" Magenta $ScrollDelayMs
        Write-ChakraLine " [*] SYDNEY AEDT TIMELOCK : $Timestamp" Gray $ScrollDelayMs

        $Voz = $null
        try {
            $Voz = New-Object System.Speech.Synthesis.SpeechSynthesizer
            $Voz.Volume = 100
        } catch { $Voz = $null }

        function Speak-Bioelectric {
            param ([string]$Phrase, [int]$Rate = 1, [int]$PauseMs = 130, [ConsoleColor]$Color = [ConsoleColor]::Cyan)
            Write-ChakraLine "[~] Bioelectric Pulse : $Phrase" $Color 8
            if ($null -ne $Voz) { $Voz.Rate = $Rate; $Voz.Speak($Phrase) }
            if ($PauseMs -gt 0) { Start-Sleep -Milliseconds $PauseMs }
        }

        # 1. Voice-Activated Gate with Automatic Fallback
        $ActivationMode = "DIRECT_BIOELECTRIC_IGNITION"
        $RecognizedPhrase = "align bioelectric magnitude"
        Write-ChakraLine "`n[*] Arming acoustic gate (${ListenTimeoutSec}s window)..." Yellow $ScrollDelayMs
        try {
            $Recognizer = New-Object System.Speech.Recognition.SpeechRecognitionEngine
            $Choices = New-Object System.Speech.Recognition.Choices
            $Choices.Add(@("release the dam", "spin the wheel", "align bioelectric magnitude", "irrigate fourteen gates"))
            $Grammar = New-Object System.Speech.Recognition.Grammar((New-Object System.Speech.Recognition.GrammarBuilder($Choices)))
            $Recognizer.LoadGrammar($Grammar)
            $Recognizer.SetInputToDefaultAudioDevice()
            $Result = $Recognizer.Recognize([TimeSpan]::FromSeconds($ListenTimeoutSec))
            if ($null -ne $Result -and $Result.Confidence -ge 0.45) {
                $RecognizedPhrase = $Result.Text
                $ActivationMode = "LIVE_MIC_VOICE_TRIGGER"
            } else {
                $ActivationMode = "AUTO_BIOELECTRIC_SPILLWAY"
            }
            $Recognizer.Dispose()
        } catch {
            $ActivationMode = "CONSOLE_BIOELECTRIC_SPILLWAY"
        }

        Speak-Bioelectric "Bioelectric magnitude aligned. Channeling high-head hydrodynamic flow and fifty microtesla geomagnetic coherence across all fourteen color coded chakra gates." 1 120 Magenta

        # 2. 14 Color-Coded Chakra Roothash + Bioelectric Potential (mV) & Biomagnetic Flux (pT)
        $Chakras14 = @(
            @{ Gate = 14; Name = "Stellar Gateway";    Spectrum = "Gold-White";    Hz = 1074.0; Mv = 95.0; Pt = 1.44; Color = [ConsoleColor]::Yellow },
            @{ Gate = 13; Name = "Universal Logos";    Spectrum = "Platinum";      Hz = 963.0;  Mv = 92.0; Pt = 1.38; Color = [ConsoleColor]::White },
            @{ Gate = 12; Name = "Galactic Aperture";  Spectrum = "Silver-Violet"; Hz = 888.0;  Mv = 89.0; Pt = 1.32; Color = [ConsoleColor]::Magenta },
            @{ Gate = 11; Name = "Soul Star (Avatar)"; Spectrum = "Magenta-Pink";  Hz = 852.0;  Mv = 86.0; Pt = 1.26; Color = [ConsoleColor]::Magenta },
            @{ Gate = 10; Name = "Causal / Zeal";      Spectrum = "Pearl-Blue";    Hz = 777.0;  Mv = 84.0; Pt = 1.20; Color = [ConsoleColor]::Cyan },
            @{ Gate = 9;  Name = "Alta Major";         Spectrum = "Turquoise";     Hz = 741.0;  Mv = 81.0; Pt = 1.15; Color = [ConsoleColor]::Cyan },
            @{ Gate = 8;  Name = "Crown (Sahasrara)";  Spectrum = "Violet-Crown";  Hz = 720.0;  Mv = 78.0; Pt = 1.10; Color = [ConsoleColor]::DarkMagenta },
            @{ Gate = 7;  Name = "Third Eye (Ajna)";   Spectrum = "Indigo";        Hz = 639.0;  Mv = 76.0; Pt = 1.05; Color = [ConsoleColor]::Blue },
            @{ Gate = 6;  Name = "Throat (Vishuddha)"; Spectrum = "Sky-Blue";      Hz = 528.0;  Mv = 74.0; Pt = 0.98; Color = [ConsoleColor]::Cyan },
            @{ Gate = 5;  Name = "Higher Heart";       Spectrum = "Seafoam-Aqua";  Hz = 492.0;  Mv = 72.0; Pt = 0.92; Color = [ConsoleColor]::DarkCyan },
            @{ Gate = 4;  Name = "Heart (Anahata)";    Spectrum = "Emerald-Green"; Hz = 432.0;  Mv = 70.0; Pt = 0.88; Color = [ConsoleColor]::Green },
            @{ Gate = 3;  Name = "Solar Plexus";       Spectrum = "Solar-Gold";    Hz = 396.0;  Mv = 68.0; Pt = 0.82; Color = [ConsoleColor]::Yellow },
            @{ Gate = 2;  Name = "Sacral / Pelvic";    Spectrum = "Tangerine";     Hz = 285.0;  Mv = 66.0; Pt = 0.76; Color = [ConsoleColor]::DarkYellow },
            @{ Gate = 1;  Name = "Root & Earth Star";  Spectrum = "Crimson-Ochre"; Hz = 174.0;  Mv = 65.0; Pt = 0.72; Color = [ConsoleColor]::Red }
        )

        $ChakraRecords = New-Object System.Collections.ArrayList
        $HashConcat = New-Object System.Text.StringBuilder

        Write-ChakraLine "`n+-- [14-CHAKRA BIOELECTRIC & BIOMAGNETIC MAGNITUDE CASCADE] ------------" Green $ScrollDelayMs
        foreach ($C in $Chakras14) {
            $Roothash = "0x" + (Get-Sha256Hex -InputText "$CorporateBody|GATE-$($C.Gate)|$($C.Name)|$($C.Spectrum)|$($C.Hz)Hz|$($C.Mv)mV|$($C.Pt)pT")
            [void]$HashConcat.Append($Roothash)

            $Line = ("| [G{0:D2}] {1,-18} | {2,-13} | {3,5:N1}mV | {4,4:N2}pT | {5}" -f $C.Gate, $C.Name, $C.Spectrum, $C.Mv, $C.Pt, $Roothash.Substring(0, 16) + "...")
            Write-ChakraLine $Line $C.Color 8

            $Rec = New-Object PSObject -Property ([ordered]@{
                Gate_Number         = $C.Gate
                Chakra_Name         = $C.Name
                Color_Band          = $C.Spectrum
                Harmonic_Hz         = $C.Hz
                Bioelectric_mV      = $C.Mv
                Biomagnetic_Flux_pT = $C.Pt
                Roothash            = $Roothash
            })
            [void]$ChakraRecords.Add($Rec)
        }

        $Chakra14MerkleRoot = "0x" + (Get-Sha256Hex -InputText $HashConcat.ToString())
        Write-ChakraLine "|" Green 0
        Write-ChakraLine "| [+] 14-CHAKRA BIOELECTRIC ROOT : $Chakra14MerkleRoot" Yellow $ScrollDelayMs
        Write-ChakraLine "+-----------------------------------------------------------------------" Green $ScrollDelayMs

        # 3. Erratic Hydro-Dam Surge & Hamster-Wheel Bioelectric Torque Loop
        $TelemetryLog = New-Object System.Collections.Generic.List[string]
        $Rng = New-Object System.Random

        Write-ChakraLine "`n+-- [HYDRO-DAM HAMSTER-WHEEL BIOELECTRIC TORQUE SURGE] -----------------" Magenta $ScrollDelayMs
        for ($rev = 1; $rev -le $WheelRevolutions; $rev++) {
            $SurgeFlowLps = [Math]::Round(58.0 + ($Rng.NextDouble() * 42.0), 2)
            $WheelRpm     = [Math]::Round(96.0 + ($Rng.NextDouble() * 54.0), 2)
            $PelvicPsi    = [Math]::Round(2.1 + ($Rng.NextDouble() * 1.4), 3)
            $MagGauss     = [Math]::Round(($GeoMagneticFluxUt / 100.0) * (1.0 + ($Rng.NextDouble() * 0.15)), 4)

            Write-ChakraLine ("| [CYCLE {0}/{1}] Surge={2} L/s | Wheel={3} RPM | Pelvic={4} PSI | Flux={5} G" -f $rev, $WheelRevolutions, $SurgeFlowLps, $WheelRpm, $PelvicPsi, $MagGauss) Yellow 10
            $TelemetryLog.Add("Cycle=$rev | Surge=${SurgeFlowLps}L/s | RPM=$WheelRpm | Pelvic=${PelvicPsi}PSI | Flux=${MagGauss}G")
        }
        Write-ChakraLine "+-----------------------------------------------------------------------" Magenta $ScrollDelayMs

        Speak-Bioelectric "Fourteen chakra roothashes and bioelectric magnitude aligned. Pelvic wall hamster wheel turbine locked in laminar harmonic equilibrium." 0 140 Cyan
        if ($null -ne $Voz) { $Voz.Dispose() }

        # 4. Build Artifact via PSObject (Immune to Line-Wrap Hash Literal Errors)
        $MasterGenesisRoot = "0x35b824082f0df87ec3af7b87ff1214034fd5e0e73bd9a736fd2bcd42c721fa57"
        if (Test-Path "MASTER_GENESIS_MINT_WITNESS.json") {
            try {
                $GenObj = Get-Content "MASTER_GENESIS_MINT_WITNESS.json" -Raw | ConvertFrom-Json
if ($GenObj.Master_Genesis_Mint_Root) { $MasterGenesisRoot = $GenObj.Master_Genesis_Mint_Root }
} catch { }
}
$VortexHash = Get-Sha256Hex -InputText ($TelemetryLog -join "`n")
$MasterVortexSeal = "0x" + (Get-Sha256Hex -InputText ("$Chakra14MerkleRoot|$VortexHash|$MasterGenesisRoot|$CorporateBody|$GeoMagneticFluxUt"))
$OutObj = New-Object PSObject
$OutObj | Add-Member -NotePropertyName "Timestamp" -NotePropertyValue $Timestamp
$OutObj | Add-Member -NotePropertyName "Entity" -NotePropertyValue $CorporateBody
$OutObj | Add-Member -NotePropertyName "Activation_Mode" -NotePropertyValue $ActivationMode
$OutObj | Add-Member -NotePropertyName "Trigger_Phrase" -NotePropertyValue $RecognizedPhrase
$OutObj | Add-Member -NotePropertyName "Geomagnetic_Baseline_uT" -NotePropertyValue $GeoMagneticFluxUt
$OutObj | Add-Member -NotePropertyName "Chakra_Gates_Count" -NotePropertyValue 14
$OutObj | Add-Member -NotePropertyName "Chakra_14_Bioelectric_Root" -NotePropertyValue $Chakra14MerkleRoot
$OutObj | Add-Member -NotePropertyName "Chakras_14_Roothashes" -NotePropertyValue $ChakraRecords
$OutObj | Add-Member -NotePropertyName "Wheel_Revolutions" -NotePropertyValue $WheelRevolutions
$OutObj | Add-Member -NotePropertyName "Telemetry_Cycles" -NotePropertyValue $TelemetryLog
$OutObj | Add-Member -NotePropertyName "Master_Genesis_Mint_Root" -NotePropertyValue $MasterGenesisRoot
$OutObj | Add-Member -NotePropertyName "Bioelectric_Vortex_SHA256" -NotePropertyValue $MasterVortexSeal
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$OutFile = Join-Path $PWD "HYDRO_DAM_HAMSTER_VORTEX_SEAL.json"
[System.IO.File]::WriteAllText($OutFile, ($OutObj | ConvertTo-Json -Depth 5), $Utf8NoBom)
Write-ChakraLine "`n[+] 14-Chakra Bioelectric Root  : $Chakra14MerkleRoot" Yellow $ScrollDelayMs
Write-ChakraLine "[+] Bioelectric Vortex SHA-256  : $MasterVortexSeal" Cyan $ScrollDelayMs
if ($AutoPush) {
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { $env:Path += ";C:\Program Files\Git\cmd" }
git add Invoke-VoiceHydroDamVortex.ps1 HYDRO_DAM_HAMSTER_VORTEX_SEAL.json
git commit -m "feat(bioelectric): v2.2.0 align 14 chakra roothashes with bioelectric & biomagnetic magnitude"
git push -u origin main
Write-ChakraLine "[+] Bioelectric 14-Chakra Vortex pushed cleanly to origin main." Green $ScrollDelayMs
}
}
}
Invoke-VoiceHydroDamVortex -AutoPush

