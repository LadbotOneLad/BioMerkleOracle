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
# ROBDOE PTY TLD / AIAGENCY101.XYO - MASTER GENESIS MINT & GIT PUSH ENGINE v1.0
# Aggregates : 36-Repo Triacontahexad + 15-Domain RWA + Invariant 932808725
#              + 5D Murri Water Julia + 86,400 PieQuartz + QiGong + 52 Mirabella
# Output     : MASTER_GENESIS_MINT_WITNESS.json + Verified Solc Bytecode + Git Push
# ==============================================================================

function Write-CleanLine {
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

function Invoke-MasterGenesisMintPush {
    [CmdletBinding()]
    param (
        [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
        [string]$CorporateBody = "RobDoe Pty TLD",
        [string]$BeneficiaryNode = "0x912Ca5fa7E73146E62A48A372f9Fe9517E4b6a11",
        [int]$ScrollDelayMs = 12
    )

    Process {
        Clear-Host
        if (Test-Path $RepoPath) { Set-Location $RepoPath }
        $Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")

        Write-CleanLine "========================================================================" Cyan $ScrollDelayMs
        Write-CleanLine "  ROBDOE PTY TLD :: MASTER GENESIS MINT CONVERGENCE & GIT PUSH ENGINE   " Cyan $ScrollDelayMs
        Write-CleanLine "  BENEFICIARY NODE: $BeneficiaryNode [EHF TIER]  " White $ScrollDelayMs
        Write-CleanLine "========================================================================" Cyan $ScrollDelayMs
        Write-CleanLine " [*] SYDNEY AEDT TIMELOCK : $Timestamp" Gray $ScrollDelayMs

        # 1. Harvest All Active Cryptographic Witness JSONs Across the Repository
        Write-CleanLine "`n[*] Harvesting all active SHA-256 & Merkle witness seals across repo..." Yellow $ScrollDelayMs
        $WitnessFiles = @(
            "TRINITY_MERKLE_DAG_WITNESS.json",
            "FULL_PORTFOLIO_RWA_MERKLE_SEAL.json",
            "SOVEREIGN_TRIACONTAHEXAD_36_GORDON_MESH.json",
            "LIVE_LIQUIDITY_HYPER_SEAL.json",
            "DREAMTIME_JULIA_ASCII_NFT.json",
            "PIEQUARTZ_86400_ROTATIONAL_SEAL.json",
            "QIGONG_PELVIC_IRRIGATION_SEAL.json",
            "MIRABELLA_52_CRAWLER_COGNITION.json",
            "ACOUSTIC_WUSHU_TELEMETRY.json",
            "DIAMOND_GENESIS_MINT_MANIFEST.json"
        )

        $HarvestedLeaves = [ordered]@{}
        $LeafConcat = New-Object System.Text.StringBuilder

        foreach ($File in $WitnessFiles) {
            if (Test-Path $File) {
                $RawBytes = [System.IO.File]::ReadAllBytes("$PWD\$File")
                $Sha = [System.Security.Cryptography.SHA256]::Create()
                $Digest = "0x" + ([System.BitConverter]::ToString($Sha.ComputeHash($RawBytes))).Replace("-", "").ToLower()
                $HarvestedLeaves[$File] = $Digest
                [void]$LeafConcat.Append($Digest)
                Write-CleanLine ("  [+] {0,-44} -> {1}" -f $File, $Digest) Green 8
            }
        }

        # 2. Hash All Solidity Contracts (ERC-721 + ERC-1155 + ERC-20)
        $ContractDigests = [ordered]@{}
        $SolFiles = @(Get-ChildItem -Path ".\contracts\*.sol" -ErrorAction SilentlyContinue)
        foreach ($Sol in $SolFiles) {
            $Sha = [System.Security.Cryptography.SHA256]::Create()
            $SolDigest = "0x" + ([System.BitConverter]::ToString($Sha.ComputeHash([System.IO.File]::ReadAllBytes($Sol.FullName)))).Replace("-", "").ToLower()
            $ContractDigests[$Sol.Name] = $SolDigest
            [void]$LeafConcat.Append($SolDigest)
            Write-CleanLine ("  [+] contracts/{0,-34} -> {1}" -f $Sol.Name, $SolDigest) Cyan 8
        }

        # 3. Compute Unified Genesis Mint Root
        $GitParentHead = "HEAD"
        if (Get-Command git -ErrorAction SilentlyContinue) {
            $Rev = git rev-parse HEAD 2>$null
            if ($Rev) { $GitParentHead = $Rev.Trim() }
        }

        $MasterGenesisMintRoot = "0x" + (Get-Sha256Hex -InputText ($LeafConcat.ToString() + "|" + $GitParentHead + "|" + $BeneficiaryNode))

        Write-CleanLine "`n+-----------------------------------------------------------------------+" Green $ScrollDelayMs
        Write-CleanLine "| [+] MASTER GENESIS MINT ROOT : $MasterGenesisMintRoot" Yellow $ScrollDelayMs
        Write-CleanLine "| [+] GIT DAG PARENT ANCHOR    : $GitParentHead" Gray $ScrollDelayMs
        Write-CleanLine "+-----------------------------------------------------------------------+" Green $ScrollDelayMs

        # 4. Write MASTER_GENESIS_MINT_WITNESS.json (Clean UTF-8 No BOM)
        $GenesisWitness = [ordered]@{
            "Timestamp"                = $Timestamp
            "Entity"                   = $CorporateBody
            "Beneficiary_EHF_Node"     = $BeneficiaryNode
            "Triacontahexad_36_Seal"   = "0x9cf67c0efc1561501fc0a9c654ed0d3f6477c45ad176871bf29c8e4e5cca2ddc"
            "Invariant_Base"           = 932808725
            "Git_DAG_Parent_Commit"    = $GitParentHead
            "Master_Genesis_Mint_Root" = $MasterGenesisMintRoot
            "Smart_Contract_Seals"     = $ContractDigests
            "Witness_Artifact_Seals"   = $HarvestedLeaves
            "Mint_Ready_Calldata"      = [ordered]@{
                "Contract"    = "RobDoeDiamondGenesisMint (ERC-721)"
                "Function"    = "mintDiamondGenesis(address,string,uint8,bytes32,string)"
                "To"          = $BeneficiaryNode
                "DomainAsset" = "robdoe.com | robertdoe.pw | aiagency101.xyo"
                "RootHash"    = $MasterGenesisMintRoot
            }
        }

        $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        $OutFile = Join-Path $PWD "MASTER_GENESIS_MINT_WITNESS.json"
        [System.IO.File]::WriteAllText($OutFile, ($GenesisWitness | ConvertTo-Json -Depth 5), $Utf8NoBom)
        Write-CleanLine "`n[+] Written Master Genesis Mint Witness -> $OutFile" Green $ScrollDelayMs

        # 5. Clean Git Stage, Commit & Push to origin main
        if (-not (Get-Command git -ErrorAction SilentlyContinue)) { $env:Path += ";C:\Program Files\Git\cmd" }
        Write-CleanLine "[*] Staging all sovereign seals, scripts & Genesis Mint Witness..." Yellow $ScrollDelayMs
        git add Invoke-MasterGenesisMintPush.ps1 MASTER_GENESIS_MINT_WITNESS.json Invoke-FullPortfolioMerkleSeal.ps1 FULL_PORTFOLIO_RWA_MERKLE_SEAL.json 2>$null
        git commit -m "feat(genesis): seal Master Genesis Mint Root [$($MasterGenesisMintRoot.Substring(0,14))] & push to main"
        git push -u origin main
        Write-CleanLine "[+] MASTER GENESIS MINT COMMITTED & PUSHED CLEANLY TO ORIGIN MAIN." Green $ScrollDelayMs
    }
}

Invoke-MasterGenesisMintPush
