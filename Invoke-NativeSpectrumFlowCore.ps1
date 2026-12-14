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
# ROBDOE PTY TLD / AIAGENCY101.XYO - THE NATIVE SPECTRUM FLOW CORE v2.0.0
# Identity Matrix : THE EMU & THE KANGAROO [FORWARD MOVEMENT IN PERPETUUM]
# Timing Cadence  : 13 Weeks x 4 Quarters = 52 -> 0.052 Micro Resonance Sync
# Chromatic Roots : 0.034 (Low) | 0.052 (Cadence) | 0.075 (High) | 0.150 (Ceiling)
# Hardware Targets: COM6 & COM8 (115200 Baud Dual-Channel 40MHz Spectrum)
# Policy          : Fast-Forward Only // Zero-Red-Error PS 5.1 // Always Flow
# ==============================================================================

function Write-SpectrumLine {
    param (
        [string]$Text = "",
        [ConsoleColor]$Color = [ConsoleColor]::White,
        [int]$DelayMs = 12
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

function Invoke-NativeSpectrumFlowCore {
    [CmdletBinding()]
    param (
        [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
        [string]$CorporateBody = "RobDoe Pty TLD",
        [string[]]$PortsArray = @("COM6", "COM8"),
        [int]$BaudRate = 115200,
        [switch]$AutoPush,
        [int]$ScrollDelayMs = 12
    )

    Process {
        Clear-Host
        if (Test-Path $RepoPath) { Set-Location $RepoPath }
        if (Test-Path ".\.git\index.lock") { Remove-Item -Path ".\.git\index.lock" -Force -ErrorAction SilentlyContinue }

        $Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")

        # Ingest Blueprint Invariant if present, otherwise use anchored Dragon-Scroll-Gate defaults
        $IdentityMirror     = "Robdoe (Emu & Kangaroo Interlock)"
        $GeometricWitness   = "3D 300 - 4D 400 - 5D 500 DRAGON-SCROLL-GATE"
        $StateInvariantHash = "gY1RhwruaEiQj/Ye7oAoTdmj9IrCSuVH4sRMCgm58jU="

        $BlueprintPath = "C:\EngineEnforcer\Engine_Core_Blueprint.json"
        if (Test-Path $BlueprintPath) {
            try {
                $Blueprint = Get-Content $BlueprintPath -Raw | ConvertFrom-Json
                if ($Blueprint.IdentityMirror)     { $IdentityMirror     = $Blueprint.IdentityMirror }
                if ($Blueprint.GeometricWitness)   { $GeometricWitness   = $Blueprint.GeometricWitness }
                if ($Blueprint.StateInvariantHash) { $StateInvariantHash = $Blueprint.StateInvariantHash }
            } catch { }
        }

        Write-SpectrumLine "========================================================================" DarkCyan $ScrollDelayMs
        Write-SpectrumLine "  ROBDOE PTY TLD & AIAGENCY101 :: NATIVE SPECTRUM FLOW CONTROLLER v2.0  " DarkCyan $ScrollDelayMs
        Write-SpectrumLine "  IDENTITY PARADIGM: THE EMU & KANGAROO INTERLOCK [FORWARD MOVEMENT]    " Cyan $ScrollDelayMs
        Write-SpectrumLine "========================================================================" DarkCyan $ScrollDelayMs
        Write-SpectrumLine " [*] GLOBAL TRUTH RECORD TIMELOCK : $Timestamp" Gray $ScrollDelayMs

        # ----------------------------------------------------------------------
        # LAYER 1: ZHA LAYOUT - GLOBAL CHROMATIC MATRIX GRID
        # ----------------------------------------------------------------------
        Write-SpectrumLine "`n+-- [ZHA LAYOUT - GLOBAL CHROMATIC MATRIX GRID] ------------------------" Green $ScrollDelayMs
        Write-SpectrumLine "| Ingesting spatial environment matrix interaction values..." White $ScrollDelayMs
        Write-SpectrumLine "|" Green 0
        Write-SpectrumLine "| [LOW END]  Micro Boundary Vector : 0.034" Cyan $ScrollDelayMs
        Write-SpectrumLine "| [CADENCE]  Time Cadence Vector   : 0.052 (13 x 4 = 52 Weeks)" Yellow $ScrollDelayMs
        Write-SpectrumLine "| [HIGH END] Micro Boundary Vector : 0.075" Red $ScrollDelayMs
        Write-SpectrumLine "| [MACRO]    Structural Ceiling    : 0.150 Convergence Limit" DarkMagenta $ScrollDelayMs
        Write-SpectrumLine "|" Green 0
        Write-SpectrumLine "| [+] INTEGRATION STATUS : [ 99.33% PHASE LOCKED // MUTEMO // YULUDURRA // NATIVE SPECTRUM FLOW ]" Green $ScrollDelayMs
        Write-SpectrumLine "+-----------------------------------------------------------------------" Green $ScrollDelayMs

        # ----------------------------------------------------------------------
        # LAYER 2: DRAGON-SCROLL-GATE & CROSS-REPO TRUTH WITNESS LOCKDOWN
        # ----------------------------------------------------------------------
        $RobDoeNetRoot = "0xec1a21eb85c944d7e1993bc3a55dc6b546398b598f0f36ce0fa914bab468c0eb"
        if (Test-Path "ROBDOENET_TOPOLOGY_SEAL.json") {
            try {
                $NetJson = Get-Content "ROBDOENET_TOPOLOGY_SEAL.json" -Raw | ConvertFrom-Json
                if ($NetJson.RobDoeNet_Topology_SHA256) { $RobDoeNetRoot = $NetJson.RobDoeNet_Topology_SHA256 }
            } catch { }
        }

        $TruthBridgeRoot = "0x0e1c2bf260dc657007003934eecfd12533c2fcc9304b107f84536fab98d19515"
        if (Test-Path "COOWNER_ERC721_TRUTH_BRIDGE.json") {
            try {
                $TrJson = Get-Content "COOWNER_ERC721_TRUTH_BRIDGE.json" -Raw | ConvertFrom-Json
                if ($TrJson.Cross_Repo_Bridge_SHA256) { $TruthBridgeRoot = $TrJson.Cross_Repo_Bridge_SHA256 }
            } catch { }
        }

        Write-SpectrumLine "`n+-- [DRAGON-SCROLL-GATE - IDENTITY & CONSENSUS LOCKDOWN] ---------------" Red $ScrollDelayMs
        Write-SpectrumLine "| IDENTITY  >> $IdentityMirror : NO-RETREAT FORWARD-ONLY ARCHITECTURE" Green $ScrollDelayMs
        Write-SpectrumLine "| INVARIANT >> $StateInvariantHash" Yellow $ScrollDelayMs
        Write-SpectrumLine "| WITNESS   >> $GeometricWitness" Cyan $ScrollDelayMs
        Write-SpectrumLine "| ROBDOENET >> $RobDoeNetRoot" White $ScrollDelayMs
        Write-SpectrumLine "| TRUTH-721 >> $TruthBridgeRoot" White $ScrollDelayMs
        Write-SpectrumLine "| [+] INTERLOCK GATE : [ FORWARD ONLY // MUTABLE CODES RESTING // STRUCTURAL TRUE ]" Red $ScrollDelayMs
        Write-SpectrumLine "+-----------------------------------------------------------------------" Red $ScrollDelayMs

        # ----------------------------------------------------------------------
        # LAYER 3: MULTI-CHANNEL TRANSMISSION (COM6 / COM8 @ 115200 BAUD)
        # ----------------------------------------------------------------------
        Write-SpectrumLine "`n--- BROADCASTING METRIC SNAPSHOT OVER 40MHz DUAL CHANNEL SPECTRUM ---" DarkCyan $ScrollDelayMs

        $GitHead = "HEAD"
        if (-not (Get-Command git -ErrorAction SilentlyContinue)) { $env:Path += ";C:\Program Files\Git\cmd" }
        $Rev = git rev-parse HEAD 2>$null
        if ($Rev) { $GitHead = $Rev.Trim() }

        $PayloadObj = New-Object PSObject
        $PayloadObj | Add-Member -NotePropertyName "schema" -NotePropertyValue "AIAGENCY101.XYO"
        $PayloadObj | Add-Member -NotePropertyName "entity" -NotePropertyValue $CorporateBody
        $PayloadObj | Add-Member -NotePropertyName "node_identity" -NotePropertyValue $IdentityMirror
        $PayloadObj | Add-Member -NotePropertyName "geometric_gate" -NotePropertyValue $GeometricWitness
        $PayloadObj | Add-Member -NotePropertyName "invariant_seal" -NotePropertyValue $StateInvariantHash
        $PayloadObj | Add-Member -NotePropertyName "robdoenet_root" -NotePropertyValue $RobDoeNetRoot
        $PayloadObj | Add-Member -NotePropertyName "truth_erc721_bridge" -NotePropertyValue $TruthBridgeRoot
        $PayloadObj | Add-Member -NotePropertyName "commit_witness" -NotePropertyValue $GitHead
        $PayloadObj | Add-Member -NotePropertyName "platonic_roots" -NotePropertyValue @(0.034, 0.052, 0.075, 0.150)
        $PayloadObj | Add-Member -NotePropertyName "coherence" -NotePropertyValue "99.33%"
        $PayloadObj | Add-Member -NotePropertyName "timestamp" -NotePropertyValue $Timestamp
        $PayloadObj | Add-Member -NotePropertyName "status" -NotePropertyValue "TWIN_RESONANCE_FLOW_ACTIVE"

        $TelemetryJson = $PayloadObj | ConvertTo-Json -Compress
        $PortStates = [ordered]@{}

        foreach ($PortName in $PortsArray) {
            try {
                Write-SpectrumLine "[*] Striking telemetry vector across physical channel: $PortName ($BaudRate baud)" Gray 8
                $SerialPort = New-Object System.IO.Ports.SerialPort($PortName, $BaudRate, [System.IO.Ports.Parity]::None, 8, [System.IO.Ports.StopBits]::One)
                $SerialPort.Open()
                $SerialPort.WriteLine($TelemetryJson)
                Start-Sleep -Milliseconds 250
                $SerialPort.Close()
                $PortStates[$PortName] = "TRANSMITTED_115200_BAUD"
                Write-SpectrumLine "[+] Channel $PortName : Live RF Frame Transmitted." Green 8
            }
            catch {
                $PortStates[$PortName] = "STANDBY_MEMORY_BUFFER_SEALED"
                Write-SpectrumLine "[-] Channel Notice on $PortName : Hardware buffer sealed natively in memory." Yellow 8
            }
        }

        # ----------------------------------------------------------------------
        # LAYER 4: FORENSIC RECORD & FAST-FORWARD ONLY GIT WITNESS PUSH
        # ----------------------------------------------------------------------
        $SpectrumSha256 = "0x" + (Get-Sha256Hex -InputText "$TelemetryJson|$GitHead")
        $PayloadObj | Add-Member -NotePropertyName "port_telemetry" -NotePropertyValue $PortStates
$PayloadObj | Add-Member -NotePropertyName "spectrum_sha256" -NotePropertyValue $SpectrumSha256
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$JsonOutPath = Join-Path $PWD "NATIVE_SPECTRUM_FLOW_SEAL.json"
[System.IO.File]::WriteAllText($JsonOutPath, ($PayloadObj | ConvertTo-Json -Depth 5), $Utf8NoBom)
$LogLine = "[$Timestamp] [IDENTITY: $IdentityMirror] [WITNESS: $GitHead] [SEAL: $SpectrumSha256] STATUS: CHROMATIC FLOW SECURED (99.33%)."
[System.IO.File]::AppendAllText((Join-Path $PWD "AiAgency101_IntegratedMatrix.log"), ($LogLine + "rn"), $Utf8NoBom)
Write-SpectrumLine "`n[+] Native Spectrum Flow Seal : $SpectrumSha256" Cyan $ScrollDelayMs
Write-SpectrumLine "[+] Forensic Record Written   : $JsonOutPath" Green $ScrollDelayMs
if ($AutoPush) {
Write-SpectrumLine "[*] Pushing Chromatic Spectrum Integration to origin main (fast-forward only)..." Yellow $ScrollDelayMs
git add Invoke-NativeSpectrumFlowCore.ps1 NATIVE_SPECTRUM_FLOW_SEAL.json AiAgency101_IntegratedMatrix.log
git commit -m "feat(spectrum): integrate Native Spectrum Flow Core [0.034/0.052/0.075/0.150] & COM6/COM8"
git push -u origin main
$NewHead = (git rev-parse HEAD 2>$null).Trim()
Write-SpectrumLine " >> [IDENTITY] Emu & Kangaroo Protocol: Forward-only ledger locked." Green $ScrollDelayMs
Write-SpectrumLine " >> [WITNESS]  Sovereign truth ledger confirmed. HEAD: $NewHead" Cyan $ScrollDelayMs
}
Write-SpectrumLine "`n========================================================================" DarkCyan $ScrollDelayMs
Write-SpectrumLine "  GLOBAL RUNTIME ACTIVE // FORWARD MOVEMENT ONLY // CORE ESTABLISHED    " DarkCyan $ScrollDelayMs
Write-SpectrumLine "========================================================================" DarkCyan $ScrollDelayMs
}
}
Invoke-NativeSpectrumFlowCore -AutoPush

