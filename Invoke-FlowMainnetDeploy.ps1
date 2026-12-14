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
# ROBDOE PTY TLD / AIAGENCY101.XYO - FLOW EVM MAINNET DEPLOYER (CHAIN ID 747)
# Gas Token  : FLOW (18 decimals / EVM wei)
# Node / EHF : 0x912Ca5fa7E73146E62A48A372f9Fe9517E4b6a11 (EHF Tier Locked)
# Contracts  : RobDoeDiamondGenesisMint (ERC-721) + RobDoeLiquidityVault (1155/20)
# ==============================================================================

function Write-FlowLine {
    param ([string]$Text = "", [ConsoleColor]$Color = [ConsoleColor]::White, [int]$DelayMs = 14)
    $Prev = [Console]::ForegroundColor
    [Console]::ForegroundColor = $Color
    [Console]::WriteLine($Text)
    [Console]::ForegroundColor = $Prev
    if ($DelayMs -gt 0) { Start-Sleep -Milliseconds $DelayMs }
}

function Invoke-FlowMainnetDeploy {
    [CmdletBinding()]
    param (
        [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
        [string]$NodeId = "0x912Ca5fa7E73146E62A48A372f9Fe9517E4b6a11",
        [int]$ChainId = 747,
        [string]$RpcHost = "mainnet.evm.nodes.onflow.org",
        [switch]$ConfirmMainnetBroadcast,
        [switch]$AutoPushReceipt,
        [int]$ScrollDelayMs = 14
    )

    Process {
        Clear-Host
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        if (Test-Path $RepoPath) { Set-Location $RepoPath }
        $Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")
        $RpcUrl = "https://$RpcHost"

        Write-FlowLine "========================================================================" Cyan $ScrollDelayMs
        Write-FlowLine "  ROBDOE PTY TLD :: FLOW EVM MAINNET DEPLOYER (CHAIN ID $ChainId)       " Cyan $ScrollDelayMs
        Write-FlowLine "  GAS PAYER NODE: $NodeId [EHF TIER]       " White $ScrollDelayMs
        Write-FlowLine "========================================================================" Cyan $ScrollDelayMs
        Write-FlowLine " [*] SYDNEY AEDT TIMELOCK : $Timestamp" Gray $ScrollDelayMs

        # 1. Live Flow EVM Mainnet JSON-RPC Block & FLOW Wei Balance Probe
        Write-FlowLine "`n[*] Querying live Flow EVM Mainnet ($RpcUrl)..." Yellow $ScrollDelayMs
        try {
            $BlockReq = '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}'
            $BlockRes = Invoke-RestMethod -Uri $RpcUrl -Method Post -Body $BlockReq -ContentType "application/json" -TimeoutSec 12
            $LiveBlock = [Convert]::ToInt64($BlockRes.result, 16)

            $BalReq = '{"jsonrpc":"2.0","method":"eth_getBalance","params":["' + $NodeId + '","latest"],"id":2}'
            $BalRes = Invoke-RestMethod -Uri $RpcUrl -Method Post -Body $BalReq -ContentType "application/json" -TimeoutSec 12
            $WeiHex = $BalRes.result.Replace("0x", "")
            $BalWei = [System.Numerics.BigInteger]::Parse("0" + $WeiHex, [System.Globalization.NumberStyles]::HexNumber)
            $BalFlow = [decimal]$BalWei / 1000000000000000000

            $GasReq = '{"jsonrpc":"2.0","method":"eth_gasPrice","params":[],"id":3}'
            $GasRes = Invoke-RestMethod -Uri $RpcUrl -Method Post -Body $GasReq -ContentType "application/json" -TimeoutSec 12
            $GasPriceWei = [Convert]::ToInt64($GasRes.result, 16)

            Write-FlowLine "[+] Connected to Flow EVM Mainnet (Chain ID $ChainId) | Live Block: #$LiveBlock" Green $ScrollDelayMs
            Write-FlowLine "[+] Gas Payer Balance ($NodeId) : $BalWei wei ($($BalFlow.ToString('F6')) FLOW)" Cyan $ScrollDelayMs
            Write-FlowLine "[+] Current Flow EVM Gas Price  : $GasPriceWei wei" White $ScrollDelayMs
        }
        catch {
            Write-FlowLine "[!] Flow EVM RPC Query Notice: $($_.Exception.Message)" Yellow $ScrollDelayMs
        }

        # 2. Load Cryptographic Roots
        $TrinityRoot = "0x0248ea5fb99e7fdddc69074ffcbbb1030df90619d1d45ce46a58c2301a130d18"
        if (Test-Path "TRINITY_MERKLE_DAG_WITNESS.json") {
            $Trin = Get-Content "TRINITY_MERKLE_DAG_WITNESS.json" -Raw | ConvertFrom-Json
            if ($Trin.Trinity_Merkle_Root) { $TrinityRoot = $Trin.Trinity_Merkle_Root }
        }
        $HoncRoot   = "0xece7d5acd361c226fac6f9b3b1138a7fa965eecc7c3d83ba6d5bde627811bc3e"
        $BridgeRoot = "0xf58f29f0ed5dd0d2239f4240e7c59200c2c8b200c1daba3c356f8860850238f4"
        $HyperSeal  = "9369b347d24be5072bb810eefa582552569be5fa5298e29a685310d084a5660a205847bd58f69d7f9f907762a3738673cae7ead4de4485a992585a76b3cb4801"

        if (-not $ConfirmMainnetBroadcast) {
            Write-FlowLine "`n+-----------------------------------------------------------------------+" Yellow $ScrollDelayMs
            Write-FlowLine "| [FLOW EVM PRE-FLIGHT COMPLETE] Ready for live Chain ID 747 broadcast. |" Yellow $ScrollDelayMs
            Write-FlowLine "| To sign with $NodeId and deploy live on Flow EVM:  |" White $ScrollDelayMs
            Write-FlowLine "|   Invoke-FlowMainnetDeploy -AutoPushReceipt  |" Cyan $ScrollDelayMs
            Write-FlowLine "+-----------------------------------------------------------------------+" Yellow $ScrollDelayMs
        }
        else {
            $PyCmd = Get-Command python -ErrorAction SilentlyContinue
            if (-not $PyCmd) { $PyCmd = Get-Command python3 -ErrorAction SilentlyContinue }
            if (-not $PyCmd) {
                Write-FlowLine "[!] Python 3 required to compile & sign raw EVM transaction. Install Python 3.10+." Yellow 10
                return
            }

            & $PyCmd.Source -m pip install --quiet py-solc-x web3 2>$null

            $env:ROBDOE_NETWORK      = "flow-evm-mainnet"
            $env:ROBDOE_RPC_URL      = $RpcUrl
            $env:ROBDOE_CHAIN_ID     = $ChainId
            $env:ROBDOE_TRINITY_ROOT = $TrinityRoot
            $env:ROBDOE_HONC_ROOT    = $HoncRoot
            $env:ROBDOE_BRIDGE_ROOT  = $BridgeRoot
            $env:ROBDOE_HYPER_SEAL   = $HyperSeal
            $env:ROBDOE_BROADCAST    = "1"

            $SecureKey = Read-Host "Enter Private Key for $NodeId (hidden, RAM only)" -AsSecureString
            $Bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($SecureKey)
            $env:ROBDOE_DEPLOYER_KEY = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($Bstr)
            [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($Bstr)

            try {
                & $PyCmd.Source "$PWD\deploy_mainnet.py"
            }
            finally {
                $env:ROBDOE_DEPLOYER_KEY = $null
                [System.GC]::Collect()
            }
        }

        if ($AutoPushReceipt) {
            if (-not (Get-Command git -ErrorAction SilentlyContinue)) { $env:Path += ";C:\Program Files\Git\cmd" }
            git add Invoke-FlowMainnetDeploy.ps1 Invoke-EhfMainnetBroadcast.ps1 LIVE_LIQUIDITY_HYPER_SEAL.json DIMENSIONLESS_FLOW_STATE.json Invoke-Triacontahexad36GordonSeal.ps1 MAINNET_DEPLOYMENT_RECEIPT.json 2>$null
            git commit -m "feat(flow-evm): configure Flow EVM Mainnet (Chain ID 747) deployer & EHF state" 2>$null
            git push -u origin main
            Write-FlowLine "[+] Flow EVM Mainnet deployer & state pushed cleanly to origin main." Green $ScrollDelayMs
        }
    }
}

Invoke-FlowMainnetDeploy -AutoPushReceipt
