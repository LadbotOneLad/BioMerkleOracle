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
# ROBDOE PTY TLD / AIAGENCY101.XYO - MASTER SOVEREIGN COMMAND DECK v2.0.0
# ==============================================================================

function Write-DeckLine {
    param (
        [string]$Text = "",
        [ConsoleColor]$Color = [ConsoleColor]::White,
        [int]$DelayMs = 10
    )
    $Prev = [Console]::ForegroundColor
    [Console]::ForegroundColor = $Color
    [Console]::WriteLine($Text)
    [Console]::ForegroundColor = $Prev
    if ($DelayMs -gt 0) { Start-Sleep -Milliseconds $DelayMs }
}

function Show-MasterBanner {
    Clear-Host
    $GitBranch = "main"
    $GitShort  = "HEAD"
    if (Get-Command git -ErrorAction SilentlyContinue) {
        $b = git rev-parse --abbrev-ref HEAD 2>$null
        $h = git rev-parse --short HEAD 2>$null
        if ($b) { $GitBranch = $b.Trim() }
        if ($h) { $GitShort  = $h.Trim() }
    }

    Write-DeckLine "========================================================================" Cyan 8
    Write-DeckLine "   ROBDOE PTY TLD // AIAGENCY101.XYO :: MASTER SOVEREIGN COMMAND DECK   " Cyan 8
    Write-DeckLine "   REPO: LadbotOneLad/BioMerkleOracle [$GitBranch @ $GitShort]            " White 8
    Write-DeckLine "========================================================================" Cyan 8
    Write-DeckLine "" White 0
    Write-DeckLine "  [1] Trinity Merkle DAG Witness      (robertdoe.pw | aiagency101.xyo | robdoe.com)" Green 8
    Write-DeckLine "  [2] Diamond Genesis Mint Engine     (HONC Nodes + ZHA Matrix + ERC-721)" Green 8
    Write-DeckLine "  [3] Supreme Lucy & RWA Guard        (40MHz Phase + Silicon + Ollama)" Green 8
    Write-DeckLine "  [4] 5D Murri Water Julia Mirror NFT (Motion Sensor + Clarity Mirror)" Cyan 8
    Write-DeckLine "  [5] 86,400 Rotational PieQuartz     (1Hz Diurnal x 32.768kHz Crystal)" Cyan 8
    Write-DeckLine "  [6] QiGong Crown-to-Pelvic Conduit  (Hydro-Aerodynamic Irrigation)" Yellow 8
    Write-DeckLine "  [7] Wushu/TaiChi/Reiki Audio Matrix (Chicano Ascension + Chest-Rig)" Magenta 8
    Write-DeckLine "  [8] Full 7-Engine Convergence Sweep (Run All + Git Push)" White 8
    Write-DeckLine "  [Q] Exit Command Deck" Gray 8
    Write-DeckLine "" White 0
    Write-DeckLine "========================================================================" Cyan 8
}

do {
    Show-MasterBanner
    $Choice = Read-Host "Select Sovereign Operation [1-8, Q]"
    switch ($Choice.ToUpper()) {
        "1" { .\Invoke-TrinityMerkleDagWitness.ps1; Read-Host "`nPress Enter to return" }
        "2" { .\Invoke-DiamondGenesisMint.ps1; Read-Host "`nPress Enter to return" }
"3" { .\Invoke-SupremePresenceGuard.ps1; Read-Host "nPress Enter to return" } "4" { .\Invoke-DreamtimeJuliaNftSeal.ps1; Read-Host "nPress Enter to return" }
"5" { .\Invoke-PieQuartz86400Seal.ps1; Read-Host "nPress Enter to return" } "6" { .\Invoke-QiGongChannelIrrigation.ps1; Read-Host "nPress Enter to return" }
"7" { .\Invoke-AcousticTelemetryMatrix.ps1; Read-Host "nPress Enter to return" } "8" { .\Invoke-TrinityMerkleDagWitness.ps1 .\Invoke-DiamondGenesisMint.ps1 .\Invoke-SupremePresenceGuard.ps1 .\Invoke-DreamtimeJuliaNftSeal.ps1 .\Invoke-PieQuartz86400Seal.ps1 .\Invoke-QiGongChannelIrrigation.ps1 .\Invoke-AcousticTelemetryMatrix.ps1 Read-Host "nAll 7 Sovereign Engines Sealed & Pushed. Press Enter to return"
}
"Q" { Write-DeckLine "n[+] Sovereign Command Deck closed cleanly." Cyan 0; break } default { Write-DeckLine "n[!] Invalid selection." Yellow 400 }
}
} while ($Choice.ToUpper() -ne "Q")
# Registered PubMed Biomechanics & Resonance Crawler
function Invoke-BiomechanicsSync { & "C:\Users\xyoai\BioMerkleOracle\Invoke-BioMechanicsResearchCrawler.ps1" }

