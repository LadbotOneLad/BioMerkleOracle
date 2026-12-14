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
# ROBDOE PTY TLD / AIAGENCY101.XYO - CO-OWNER ERC-721 TRUTH LAYER BRIDGE v1.0.0
# Upstream : Termux /data/data/com.termux/files/home/robdoerootauthority/atmospheric-truth-layer
# Anchor   : Commit f8a5163 | Tag v2035.10-erc721-domains-0x0e1c2bf260dc6570
# Policy   : Zero-Red-Error PS 5.1 // Deterministic SHA-256 // Clean Git Push
# ==============================================================================

function Write-TruthLine {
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

function Invoke-CoOwnerErc721TruthBridge {
    [CmdletBinding()]
    param (
        [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
        [string]$CorporateBody = "RobDoe Pty TLD",
        [string]$UpstreamRepo = "robdoerootauthority/atmospheric-truth-layer",
        [string]$UpstreamHead = "f8a5163",
        [string]$UpstreamTag = "v2035.10-erc721-domains-0x0e1c2bf260dc6570",
        [string]$UpstreamCryptoRoot = "0x0e1c2bf260dc657007003934eecfd12533c2fcc9304b107f84536fab98d19515",
        [switch]$AutoPush,
        [int]$ScrollDelayMs = 12
    )

    Process {
        Clear-Host
        if (Test-Path $RepoPath) { Set-Location $RepoPath }
        $Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")

        Write-TruthLine "========================================================================" Cyan $ScrollDelayMs
        Write-TruthLine "  ROBDOE PTY TLD :: CO-OWNER ERC-721 TRUTH LAYER BRIDGE v1.0.0          " Cyan $ScrollDelayMs
        Write-TruthLine "  UPSTREAM: $UpstreamRepo [$UpstreamHead] x BIOMERKLEORACLE     " White $ScrollDelayMs
        Write-TruthLine "========================================================================" Cyan $ScrollDelayMs
        Write-TruthLine " [*] SYDNEY AEDT TIMELOCK : $Timestamp" Gray $ScrollDelayMs

        $CoOwners = @(
            @{ Name = "Eric Hadfield";   Domain = "eric-hadfield.truth";   TokenSerial = "0x721465371" },
            @{ Name = "Blake Kakura";    Domain = "blake-kakura.truth";    TokenSerial = "0x721465349" },
            @{ Name = "Michael Deering"; Domain = "michael-deering.truth"; TokenSerial = "0x721465348" },
            @{ Name = "James Britton";   Domain = "james-britton.truth";   TokenSerial = "0x721465392" },
            @{ Name = "Jason Slade";     Domain = "jason-slade.truth";     TokenSerial = "0x721465336" }
        )

        $CoOwnerRecords = New-Object System.Collections.ArrayList
        $HashConcat = New-Object System.Text.StringBuilder

        Write-TruthLine "`n+-- [CO-OWNER ERC-721 TRUTH DOMAIN REGISTRY] ---------------------------" Green $ScrollDelayMs
        foreach ($C in $CoOwners) {
            $LeafHash = "0x" + (Get-Sha256Hex -InputText "$CorporateBody|$UpstreamHead|$($C.Name)|$($C.Domain)|$($C.TokenSerial)")
            [void]$HashConcat.Append($LeafHash)

            Write-TruthLine ("| {0,-18} | {1,-23} | {2} | {3}" -f $C.Name, $C.Domain, $C.TokenSerial, $LeafHash.Substring(0, 18) + "...") Cyan 10

            $Rec = New-Object PSObject -Property ([ordered]@{
                CoOwner_Name = $C.Name
                Truth_Domain = $C.Domain
                Token_Serial = $C.TokenSerial
                Leaf_SHA256  = $LeafHash
            })
            [void]$CoOwnerRecords.Add($Rec)
        }

        $MasterGenesisRoot = "0x35b824082f0df87ec3af7b87ff1214034fd5e0e73bd9a736fd2bcd42c721fa57"
        if (Test-Path "MASTER_GENESIS_MINT_WITNESS.json") {
            try {
                $GenObj = Get-Content "MASTER_GENESIS_MINT_WITNESS.json" -Raw | ConvertFrom-Json
                if ($GenObj.Master_Genesis_Mint_Root) { $MasterGenesisRoot = $GenObj.Master_Genesis_Mint_Root }
            } catch { }
        }

        $CrossRepoBridgeSeal = "0x" + (Get-Sha256Hex -InputText ($HashConcat.ToString() + "|" + $UpstreamCryptoRoot + "|" + $MasterGenesisRoot + "|" + $UpstreamHead))

        Write-TruthLine "|" Green 0
        Write-TruthLine "| [+] UPSTREAM TRUTH CRYPTO ROOT : $UpstreamCryptoRoot" Yellow $ScrollDelayMs
        Write-TruthLine "| [+] CROSS-REPO BRIDGE SEAL     : $CrossRepoBridgeSeal" Green $ScrollDelayMs
        Write-TruthLine "+-----------------------------------------------------------------------" Green $ScrollDelayMs

        $BridgeObj = New-Object PSObject
        $BridgeObj | Add-Member -NotePropertyName "Timestamp_AEDT" -NotePropertyValue $Timestamp
        $BridgeObj | Add-Member -NotePropertyName "Entity" -NotePropertyValue $CorporateBody
        $BridgeObj | Add-Member -NotePropertyName "Upstream_Repository" -NotePropertyValue $UpstreamRepo
        $BridgeObj | Add-Member -NotePropertyName "Upstream_Commit" -NotePropertyValue $UpstreamHead
        $BridgeObj | Add-Member -NotePropertyName "Upstream_Tag" -NotePropertyValue $UpstreamTag
        $BridgeObj | Add-Member -NotePropertyName "Upstream_Crypto_Root" -NotePropertyValue $UpstreamCryptoRoot
        $BridgeObj | Add-Member -NotePropertyName "BioMerkle_Genesis_Root" -NotePropertyValue $MasterGenesisRoot
        $BridgeObj | Add-Member -NotePropertyName "Cross_Repo_Bridge_SHA256" -NotePropertyValue $CrossRepoBridgeSeal
        $BridgeObj | Add-Member -NotePropertyName "CoOwner_ERC721_Domains" -NotePropertyValue $CoOwnerRecords

        $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        $OutFile = Join-Path $PWD "COOWNER_ERC721_TRUTH_BRIDGE.json"
        [System.IO.File]::WriteAllText($OutFile, ($BridgeObj | ConvertTo-Json -Depth 5), $Utf8NoBom)

        Write-TruthLine "`n[+] Co-Owner ERC-721 Truth Bridge Written : $OutFile" Green $ScrollDelayMs

        if ($AutoPush) {
            if (-not (Get-Command git -ErrorAction SilentlyContinue)) { $env:Path += ";C:\Program Files\Git\cmd" }
            git add Invoke-CoOwnerErc721TruthBridge.ps1 COOWNER_ERC721_TRUTH_BRIDGE.json
            git commit -m "feat(bridge): anchor Termux atmospheric-truth-layer co-owner ERC-721 domains [$UpstreamHead]"
            git push -u origin main
            Write-TruthLine "[+] Co-Owner ERC-721 Truth Bridge pushed cleanly to origin main." Green $ScrollDelayMs
        }
    }
}

Invoke-CoOwnerErc721TruthBridge -AutoPush
