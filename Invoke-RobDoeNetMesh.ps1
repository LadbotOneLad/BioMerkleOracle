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
# ROBDOE PTY TLD / AIAGENCY101.XYO - ROBDOENET SOVEREIGN MESH ENGINE v1.1.0
# Network  : RobDoeNet (Hybrid Web2 ICANN Auto-Mint + Web3 TLD + Flow EVM 747)
# Wallets  : 0x84CA...2018 (Self) | 0xabf4...F5aD (Self) | 0x1AE2...381c (aiagency101.xyo)
# Policy   : Zero-Red-Error PS 5.1 // Deterministic SHA-256 // Clean Git Push
# ==============================================================================

function Write-NetLine {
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

function Invoke-RobDoeNetMesh {
    [CmdletBinding()]
    param (
        [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
        [string]$CorporateBody = "RobDoe Pty TLD",
        [string]$NetworkName = "RobDoeNet",
        [string]$EhfNodeId = "0x912Ca5fa7E73146E62A48A372f9Fe9517E4b6a11",
        [switch]$AutoPush,
        [int]$ScrollDelayMs = 12
    )

    Process {
        Clear-Host
        if (Test-Path $RepoPath) { Set-Location $RepoPath }
        $Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")

        Write-NetLine "========================================================================" Cyan $ScrollDelayMs
        Write-NetLine "  ROBDOE PTY TLD :: ROBDOENET SOVEREIGN HYBRID MESH TOPOLOGY v1.1.0     " Cyan $ScrollDelayMs
        Write-NetLine "  AUTO-MINT DNS ON-CHAIN x SELF-CUSTODY VAULTS x aiagency101.xyo        " White $ScrollDelayMs
        Write-NetLine "========================================================================" Cyan $ScrollDelayMs
        Write-NetLine " [*] ROBDOENET TIMELOCK : $Timestamp" Gray $ScrollDelayMs

        # 1. Define RobDoeNet 6-Plane Routing & Custody Topology
        $RoutingPlanes = @(
            @{ Plane = "PLANE-01-CORE-WEB2";    Nodes = @("robdoe.com", "robertdoe.pw");                                                  Endpoint = "34.68.218.70 (Auto-Mint DNS ON)";   Role = "Primary Sovereign Gateway" },
            @{ Plane = "PLANE-02-WEB3-TLDS";    Nodes = @("aiagency101.xyo", "robertdoe.zil", "soakdoe.her", "surchargedoe.her");         Endpoint = "Polygon / Unstoppable On-Chain";   Role = "Perpetual Deed Resolution" },
            @{ Plane = "PLANE-03-CUSTODY-MESH"; Nodes = @("0x84CA4aFC3F395ebc0b519680B546Cd604C9c2018", "0xabf4e0A237E4632b1740fdBe118162aA33b4F5aD"); Endpoint = "Self-Custody Hardware/Key Vaults"; Role = "Primary Self-Custody Vaults" },
            @{ Plane = "PLANE-04-XYO-RESOLVER"; Nodes = @("0x1AE2AF702063d304F8EBAC2153c91D79c62E381c -> aiagency101.xyo");               Endpoint = "Custody Lite Reverse-Resolution";  Role = "aiagency101.xyo Primary Target" },
            @{ Plane = "PLANE-05-BRAND-MESH";   Nodes = @("RomanTicio.com", "SoakDoe.pw", "SurchargeDoe.pw", "Theonlyio.com", "Web3Io.pw"); Endpoint = "34.68.218.70 (Auto-Renew ON)";     Role = "Protected Commercial Edge" },
            @{ Plane = "PLANE-06-FLOW-EVM";     Nodes = @($EhfNodeId, "127.0.0.1:11434");                                                 Endpoint = "mainnet.evm.nodes.onflow.org:747"; Role = "EHF Settlement & Local Silicon" }
        )

        $PlaneRecords = New-Object System.Collections.ArrayList
        $HashConcat = New-Object System.Text.StringBuilder

        Write-NetLine "`n+-- [ROBDOENET 6-PLANE SOVEREIGN ROUTING & CUSTODY TOPOLOGY] -----------" Green $ScrollDelayMs
        foreach ($P in $RoutingPlanes) {
            $NodeListStr = ($P.Nodes -join ", ")
            $PlaneHash = "0x" + (Get-Sha256Hex -InputText "$NetworkName|$CorporateBody|$($P.Plane)|$NodeListStr|$($P.Endpoint)")
            [void]$HashConcat.Append($PlaneHash)

            Write-NetLine ("| [{0}] {1,-32} | {2}" -f $P.Plane, $P.Role, $PlaneHash.Substring(0, 18) + "...") Cyan 8
            Write-NetLine ("|     Nodes: {0}" -f $NodeListStr) White 6

            $Rec = New-Object PSObject -Property ([ordered]@{
                Plane_ID      = $P.Plane
                Role          = $P.Role
                Nodes         = $P.Nodes
                Target_Fabric = $P.Endpoint
                Plane_SHA256  = $PlaneHash
            })
            [void]$PlaneRecords.Add($Rec)
        }

        # 2. Cross-Bind to Master Genesis Mint Root & 14-Chakra Bioelectric Root
        $MasterGenesisRoot = "0x35b824082f0df87ec3af7b87ff1214034fd5e0e73bd9a736fd2bcd42c721fa57"
        if (Test-Path "MASTER_GENESIS_MINT_WITNESS.json") {
            try {
                $GenObj = Get-Content "MASTER_GENESIS_MINT_WITNESS.json" -Raw | ConvertFrom-Json
                if ($GenObj.Master_Genesis_Mint_Root) { $MasterGenesisRoot = $GenObj.Master_Genesis_Mint_Root }
            } catch { }
        }

        $Chakra14Root = "0xc571638dd7e9437f52237c22b3e181ca3aa35034796ea085a8067efa0ee7e63e"
        if (Test-Path "HYDRO_DAM_HAMSTER_VORTEX_SEAL.json") {
            try {
                $ChkObj = Get-Content "HYDRO_DAM_HAMSTER_VORTEX_SEAL.json" -Raw | ConvertFrom-Json
                if ($ChkObj.Chakra_14_Bioelectric_Root) { $Chakra14Root = $ChkObj.Chakra_14_Bioelectric_Root }
            } catch { }
        }

        $RobDoeNetRoot = "0x" + (Get-Sha256Hex -InputText ($HashConcat.ToString() + "|" + $MasterGenesisRoot + "|" + $Chakra14Root))

        Write-NetLine "|" Green 0
        Write-NetLine "| [+] ROBDOENET TOPOLOGY ROOT  : $RobDoeNetRoot" Yellow $ScrollDelayMs
        Write-NetLine "| [+] MASTER GENESIS MINT ROOT : $MasterGenesisRoot" Gray $ScrollDelayMs
        Write-NetLine "+-----------------------------------------------------------------------" Green $ScrollDelayMs

        # 3. Write ROBDOENET_TOPOLOGY_SEAL.json
        $NetObj = New-Object PSObject
        $NetObj | Add-Member -NotePropertyName "Timestamp_AEDT" -NotePropertyValue $Timestamp
        $NetObj | Add-Member -NotePropertyName "Network_Name" -NotePropertyValue $NetworkName
        $NetObj | Add-Member -NotePropertyName "Operator_Entity" -NotePropertyValue $CorporateBody
        $NetObj | Add-Member -NotePropertyName "DNS_Auto_Mint_OnChain" -NotePropertyValue $true
        $NetObj | Add-Member -NotePropertyName "Custody_Wallets" -NotePropertyValue ([ordered]@{
            "Self_Custody_Primary"   = "0x84CA4aFC3F395ebc0b519680B546Cd604C9c2018"
            "Self_Custody_Secondary" = "0xabf4e0A237E4632b1740fdBe118162aA33b4F5aD"
            "Custody_Lite_Resolver"  = @{ Address = "0x1AE2AF702063d304F8EBAC2153c91D79c62E381c"; Resolves_To = "aiagency101.xyo" }
            "EHF_Settlement_Node"    = $EhfNodeId
        })
        $NetObj | Add-Member -NotePropertyName "Master_Genesis_Mint_Root" -NotePropertyValue $MasterGenesisRoot
        $NetObj | Add-Member -NotePropertyName "Chakra_14_Bioelectric_Root" -NotePropertyValue $Chakra14Root
        $NetObj | Add-Member -NotePropertyName "RobDoeNet_Topology_SHA256" -NotePropertyValue $RobDoeNetRoot
        $NetObj | Add-Member -NotePropertyName "Routing_Planes" -NotePropertyValue $PlaneRecords

        $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        $OutFile = Join-Path $PWD "ROBDOENET_TOPOLOGY_SEAL.json"
        [System.IO.File]::WriteAllText($OutFile, ($NetObj | ConvertTo-Json -Depth 5), $Utf8NoBom)

        Write-NetLine "`n[+] RobDoeNet Topology Seal Written : $OutFile" Green $ScrollDelayMs

        if ($AutoPush) {
            if (-not (Get-Command git -ErrorAction SilentlyContinue)) { $env:Path += ";C:\Program Files\Git\cmd" }
            git add Invoke-RobDoeNetMesh.ps1 ROBDOENET_TOPOLOGY_SEAL.json
            git commit -m "feat(robdoenet): v1.1.0 bind self-custody wallets & aiagency101.xyo resolver to RobDoeNet"
            git push -u origin main
            Write-NetLine "[+] RobDoeNet Topology Seal pushed cleanly to origin main." Green $ScrollDelayMs
        }
    }
}

Invoke-RobDoeNetMesh -AutoPush
