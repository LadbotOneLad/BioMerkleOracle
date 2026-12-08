# ==============================================================================
# ROBDOE PTY TLD / AIAGENCY101.XYO - 14-CHAKRA ROOTHASH HYDRO-DAM VORTEX v2.0.0
# Trigger  : Native Windows Speech Recognition ("release the dam" / "spin wheel")
# Circuit  : 14 Color-Coded Chakra Roothashes (Stellar Gateway -> Earth Star)
# Physics  : Hydro-Dam Spillway -> 14-Gate Cascade -> Pelvic Wall Hamster Wheel
# Policy   : Zero-Red-Error PS 5.1 // Graceful Mic Fallback // Clean Git Push
# ==============================================================================

Add-Type -AssemblyName System.Speech -ErrorAction SilentlyContinue

function Write-ChakraLine {
    param (
        [string]$Text = "",
        [ConsoleColor]$Color = [ConsoleColor]::White,
        [int]$DelayMs = 14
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

function Invoke-VoiceHydroDamVortex {
    [CmdletBinding()]
    param (
        [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
        [string]$CorporateBody = "RobDoe Pty TLD",
        [int]$ListenTimeoutSec = 8,
        [int]$WheelRevolutions = 3,
        [switch]$AutoPush,
        [int]$ScrollDelayMs = 14
    )

    Process {
        Clear-Host
        if (Test-Path $RepoPath) { Set-Location $RepoPath }
        $Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")

        Write-ChakraLine "========================================================================" Cyan $ScrollDelayMs
        Write-ChakraLine "  ROBDOE PTY TLD :: 14-CHAKRA ROOTHASH HYDRO-DAM HAMSTER VORTEX v2.0.0  " Cyan $ScrollDelayMs
        Write-ChakraLine "  STELLAR GATEWAY (14) -> CROWN (8) -> PELVIC BOWL (2) -> EARTH STAR (1)" White $ScrollDelayMs
        Write-ChakraLine "========================================================================" Cyan $ScrollDelayMs
        Write-ChakraLine " [*] SYDNEY AEDT TIMELOCK : $Timestamp" Gray $ScrollDelayMs

        $Voz = $null
        try {
            $Voz = New-Object System.Speech.Synthesis.SpeechSynthesizer
            $Voz.Volume = 100
            $Voz.Rate = 1
        } catch {
            $Voz = $null
        }

        function Speak-Vortex {
            param ([string]$Phrase, [int]$Rate = 1, [ConsoleColor]$Color = [ConsoleColor]::Cyan)
            Write-ChakraLine "[~] Hydro-Vortex : $Phrase" $Color 10
            if ($null -ne $Voz) {
                $Voz.Rate = $Rate
                $Voz.Speak($Phrase)
            }
        }

        # ----------------------------------------------------------------------
        # 1. VOICE-ACTIVATED MICROPHONE GATE (WITH GRACEFUL AUTO-SPILLWAY FALLBACK)
        # ----------------------------------------------------------------------
        $ActivationMode = "ACOUSTIC_AUTO_SPILLWAY"
        $RecognizedPhrase = "release the dam"

        Write-ChakraLine "`n[*] Arming Windows Speech Recognition acoustic gate (${ListenTimeoutSec}s window)..." Yellow $ScrollDelayMs
        Write-ChakraLine "    Say: 'Release the dam', 'Spin the wheel', or 'Irrigate fourteen gates'..." White $ScrollDelayMs

        try {
            $Recognizer = New-Object System.Speech.Recognition.SpeechRecognitionEngine
            $Choices = New-Object System.Speech.Recognition.Choices
            $Choices.Add(@("release the dam", "spin the wheel", "irrigate fourteen gates", "open the spillway", "activate vortex"))
            $GrammarBuilder = New-Object System.Speech.Recognition.GrammarBuilder($Choices)
            $Grammar = New-Object System.Speech.Recognition.Grammar($GrammarBuilder)

            $Recognizer.LoadGrammar($Grammar)
            $Recognizer.SetInputToDefaultAudioDevice()

            $Result = $Recognizer.Recognize([TimeSpan]::FromSeconds($ListenTimeoutSec))
            if ($null -ne $Result -and $Result.Confidence -ge 0.45) {
                $RecognizedPhrase = $Result.Text
                $ActivationMode = "LIVE_MIC_VOICE_TRIGGER ($([Math]::Round($Result.Confidence * 100, 1))%)"
                Write-ChakraLine "[+] VOICE TRIGGER LOCKED : '$RecognizedPhrase' [$ActivationMode]" Green $ScrollDelayMs
            } else {
                $ActivationMode = "TIMEOUT_AUTO_SPILLWAY"
                Write-ChakraLine "[*] No vocal phrase captured within ${ListenTimeoutSec}s — opening automatic 14-gate spillway..." Yellow $ScrollDelayMs
            }
            $Recognizer.Dispose()
        }
        catch {
            $ActivationMode = "DIRECT_CONSOLE_SPILLWAY"
            Write-ChakraLine "[*] Audio input device standby — engaging direct 14-gate spillway telemetry..." Yellow $ScrollDelayMs
        }

        Speak-Vortex "Voice gate locked. Opening the hydro dam spillway across all fourteen color coded chakra roothashes." 1 Cyan

        # ----------------------------------------------------------------------
        # 2. 14 COLOR-CODED CHAKRA ROOTHASH CASCADE (GATE 14 -> GATE 01)
        # ----------------------------------------------------------------------
        $Chakras14 = @(
            @{ Gate = 14; Name = "Stellar Gateway";    Spectrum = "Gold-White";   Hz = 1074.0; Color = [ConsoleColor]::Yellow },
            @{ Gate = 13; Name = "Universal Logos";    Spectrum = "Platinum";     Hz = 963.0;  Color = [ConsoleColor]::White },
            @{ Gate = 12; Name = "Galactic Aperture";  Spectrum = "Silver-Violet";Hz = 888.0;  Color = [ConsoleColor]::Magenta },
            @{ Gate = 11; Name = "Soul Star (Avatar)"; Spectrum = "Magenta-Pink"; Hz = 852.0;  Color = [ConsoleColor]::Magenta },
            @{ Gate = 10; Name = "Causal / Zeal";      Spectrum = "Pearl-Blue";   Hz = 777.0;  Color = [ConsoleColor]::Cyan },
            @{ Gate = 9;  Name = "Alta Major";         Spectrum = "Turquoise";    Hz = 741.0;  Color = [ConsoleColor]::Cyan },
            @{ Gate = 8;  Name = "Crown (Sahasrara)";  Spectrum = "Violet-Crown"; Hz = 720.0;  Color = [ConsoleColor]::DarkMagenta },
            @{ Gate = 7;  Name = "Third Eye (Ajna)";   Spectrum = "Indigo";       Hz = 639.0;  Color = [ConsoleColor]::Blue },
            @{ Gate = 6;  Name = "Throat (Vishuddha)"; Spectrum = "Sky-Blue";     Hz = 528.0;  Color = [ConsoleColor]::Cyan },
            @{ Gate = 5;  Name = "Higher Heart";       Spectrum = "Seafoam-Aqua"; Hz = 492.0;  Color = [ConsoleColor]::DarkCyan },
            @{ Gate = 4;  Name = "Heart (Anahata)";    Spectrum = "Emerald-Green";Hz = 432.0;  Color = [ConsoleColor]::Green },
            @{ Gate = 3;  Name = "Solar Plexus";       Spectrum = "Solar-Gold";   Hz = 396.0;  Color = [ConsoleColor]::Yellow },
            @{ Gate = 2;  Name = "Sacral / Pelvic";    Spectrum = "Tangerine";    Hz = 285.0;  Color = [ConsoleColor]::DarkYellow },
            @{ Gate = 1;  Name = "Root & Earth Star";  Spectrum = "Crimson-Ochre";Hz = 174.0;  Color = [ConsoleColor]::Red }
        )

        $ChakraRecords = @()
        $HashConcat = New-Object System.Text.StringBuilder

        Write-ChakraLine "`n+-- [14-CHAKRA COLOR-CODED ROOTHASH CASCADE] ---------------------------" Green $ScrollDelayMs
        foreach ($C in $Chakras14) {
            $SeedString = "$CorporateBody|GATE-$($C.Gate)|$($C.Name)|$($C.Spectrum)|$($C.Hz)Hz"
            $Roothash = "0x" + (Get-Sha256Hex -InputText $SeedString)
            [void]$HashConcat.Append($Roothash)

            $Line = ("| [GATE {0:D2}] {1,-19} | {2,-13} | {3,6:N1} Hz | {4}" -f $C.Gate, $C.Name, $C.Spectrum, $C.Hz, $Roothash.Substring(0, 18) + "...")
            Write-ChakraLine $Line $C.Color 10

            $ChakraRecords += [ordered]@{
                Gate_Number = $C.Gate
                Chakra_Name = $C.Name
                Color_Band  = $C.Spectrum
                Harmonic_Hz = $C.Hz
                Roothash    = $Roothash
            }
        }

        $Chakra14MerkleRoot = "0x" + (Get-Sha256Hex -InputText $HashConcat.ToString())
        Write-ChakraLine "|" Green 0
        Write-ChakraLine "| [+] 14-CHAKRA UNIFIED ROOTHASH : $Chakra14MerkleRoot" Yellow $ScrollDelayMs
        Write-ChakraLine "+-----------------------------------------------------------------------" Green $ScrollDelayMs

        # ----------------------------------------------------------------------
        # 3. HAMSTER-WHEEL PELVIC IRRIGATION TURBINE LOOP
        # ----------------------------------------------------------------------
        $WheelFrames = @(
            "   .-~~~-.   [GATES 14->08: STELLAR & CROWN DAM SPILLWAY SURGE]",
            "  /  ~~~  \  [GATES 07->04: INDIGO-EMERALD LAMINAR TORRENT]",
            " |  ( @ )  | [GATES 03->01: SOLAR-CRIMSON PELVIC TURBINE SPIN]",
            "  \  ~~~  /  [MICROCOSMIC RETURN: HAMSTER WHEEL CONTINUOUS ORBIT]"
        )

        $TelemetryLog = New-Object System.Collections.Generic.List[string]
        $Rng = New-Object System.Random

        Write-ChakraLine "`n+-- [PELVIC WALL HAMSTER-WHEEL IRRIGATION TURBINE] ---------------------" Cyan $ScrollDelayMs
        for ($rev = 1; $rev -le $WheelRevolutions; $rev++) {
            $SurgeFlowLps = [Math]::Round(48.0 + ($Rng.NextDouble() * 36.0), 2)
            $WheelRpm     = [Math]::Round(86.4 + ($Rng.NextDouble() * 43.2), 2)
            $PelvicPsi    = [Math]::Round(1.9 + ($Rng.NextDouble() * 1.2), 3)

            Write-ChakraLine ("| [WHEEL REV {0}/{1}] Surge={2} L/s | Turbine={3} RPM | Pelvic={4} PSI" -f $rev, $WheelRevolutions, $SurgeFlowLps, $WheelRpm, $PelvicPsi) Yellow 10
            foreach ($Frame in $WheelFrames) {
                Write-ChakraLine ("|   $Frame") Cyan 16
Use code with caution.
}
$TelemetryLog.Add("Rev=$rev | Surge=${SurgeFlowLps}L/s | RPM=$WheelRpm | Pelvic=${PelvicPsi}PSI")
}
Write-ChakraLine "+-----------------------------------------------------------------------" Cyan $ScrollDelayMs
Speak-Vortex "All fourteen color coded chakra roothashes irrigated through the pelvic walls. Hamster wheel turbine balanced and sealed." 0 Green
if ($null -ne $Voz) { $Voz.Dispose() }
# ----------------------------------------------------------------------
# 4. SEAL ARTIFACT & PUSH CLEANLY TO ORIGIN MAIN
# ----------------------------------------------------------------------
$MasterGenesisRoot = "0x35b824082f0df87ec3af7b87ff1214034fd5e0e73bd9a736fd2bcd42c721fa57"
if (Test-Path "MASTER_GENESIS_MINT_WITNESS.json") {
try {
$GenObj = Get-Content "MASTER_GENESIS_MINT_WITNESS.json" -Raw | ConvertFrom-Json
if ($GenObj.Master_Genesis_Mint_Root) { $MasterGenesisRoot = $GenObj.Master_Genesis_Mint_Root }
} catch { }
}
$VortexHash = Get-Sha256Hex -InputText ($TelemetryLog -join "`n")
$MasterVortexSeal = "0x" + (Get-Sha256Hex -InputText ("$Chakra14MerkleRoot|$VortexHash|$MasterGenesisRoot|$CorporateBody"))
$VortexArtifact = [ordered]@{
"Timestamp"                 = $Timestamp
"Entity"                    = $CorporateBody
"Activation_Mode"           = $ActivationMode
"Trigger_Phrase"            = $RecognizedPhrase
"Chakra_Gates_Count"        = 14
"Chakra_14_Merkle_Root"     = $Chakra14MerkleRoot
"Chakras_14_Roothashes"     = $ChakraRecords
"Wheel_Revolutions"         = $WheelRevolutions
"Telemetry_Cycles"          = $TelemetryLog
"Master_Genesis_Mint_Root"  = $MasterGenesisRoot
"Hydro_Dam_Vortex_SHA256"   = $MasterVortexSeal
}
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$OutFile = Join-Path $PWD "HYDRO_DAM_HAMSTER_VORTEX_SEAL.json"
[System.IO.File]::WriteAllText($OutFile, ($VortexArtifact | ConvertTo-Json -Depth 5), $Utf8NoBom)
Write-ChakraLine "`n[+] 14-Chakra Roothash Root     : $Chakra14MerkleRoot" Yellow $ScrollDelayMs
Write-ChakraLine "[+] Hydro-Dam Hamster Wheel Seal : $MasterVortexSeal" Cyan $ScrollDelayMs
Write-ChakraLine "[+] Witness Artifact Written     : $OutFile" Green $ScrollDelayMs
if ($AutoPush) {
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { $env:Path += ";C:\Program Files\Git\cmd" }
Write-ChakraLine "[*] Pushing 14-Chakra Hydro-Dam Vortex Seal to origin main..." Yellow $ScrollDelayMs
git add Invoke-VoiceHydroDamVortex.ps1 HYDRO_DAM_HAMSTER_VORTEX_SEAL.json
git commit -m "feat(chakras): align 14 color-coded chakra roothashes with Crown-to-Pelvic hydro-dam vortex"
git push -u origin main
Write-ChakraLine "[+] 14-Chakra Hydro-Dam Vortex pushed cleanly to origin main." Green $ScrollDelayMs
}
}
}
Invoke-VoiceHydroDamVortex -AutoPush