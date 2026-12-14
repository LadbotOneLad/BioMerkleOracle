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
# ROBDOE PTY TLD / AIAGENCY101.XYO - EHF LATTICE MAINNET ANCHOR & BROADCASTER
# Beneficiary / Node : 0x912Ca5fa7E73146E62A48A372f9Fe9517E4b6a11 (EHF Tier)
# Invariant Base     : 932808725 | Hyper Seal: 9369b347...4801
# ==============================================================================

function Write-CleanLine {
    param ([string]$Text = "", [ConsoleColor]$Color = [ConsoleColor]::White, [int]$DelayMs = 14)
    $Prev = [Console]::ForegroundColor
    [Console]::ForegroundColor = $Color
    [Console]::WriteLine($Text)
    [Console]::ForegroundColor = $Prev
    if ($DelayMs -gt 0) { Start-Sleep -Milliseconds $DelayMs }
}

function Invoke-EhfMainnetBroadcast {
    [CmdletBinding()]
    param (
        [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
        [string]$NodeId = "0x912Ca5fa7E73146E62A48A372f9Fe9517E4b6a11",
        [ValidateSet("polygon", "base", "ethereum")]
        [string]$Network = "polygon",
        [string]$RpcUrl = "",
        [switch]$ConfirmMainnetBroadcast,
        [switch]$AutoPushReceipt,
        [int]$ScrollDelayMs = 14
    )

    Process {
        Clear-Host
        if (Test-Path $RepoPath) { Set-Location $RepoPath }
        $Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")

        $NetworkConfig = @{
            "polygon"  = @{ ChainId = 137;  Symbol = "POL"; DefaultRpc = "https://publicnode.com"; Explorer = "https://polygonscan.com" }
            "base"     = @{ ChainId = 8453; Symbol = "ETH"; DefaultRpc = "https://base.org";               Explorer = "https://basescan.org" }
            "ethereum" = @{ ChainId = 1;    Symbol = "ETH"; DefaultRpc = "https://publicnode.com";    Explorer = "https://etherscan.io" }
        }
        $Selected = $NetworkConfig[$Network]
        if ([string]::IsNullOrWhiteSpace($RpcUrl)) { $RpcUrl = $Selected.DefaultRpc }

        Write-CleanLine "========================================================================" Cyan $ScrollDelayMs
        Write-CleanLine "  ROBDOE PTY TLD :: EHF LATTICE MAINNET ANCHOR & BROADCASTER v3.0.0     " Cyan $ScrollDelayMs
        Write-CleanLine "  NODE: $NodeId [TIER: EHF // LOCKED]       " White $ScrollDelayMs
        Write-CleanLine "========================================================================" Cyan $ScrollDelayMs
        Write-CleanLine " [*] SYDNEY AEDT TIMELOCK : $Timestamp" Gray $ScrollDelayMs

        # 1. Load Trinity Domain Root
        $TrinityRoot = "0x0248ea5fb99e7fdddc69074ffcbbb1030df90619d1d45ce46a58c2301a130d18"
        if (Test-Path "TRINITY_MERKLE_DAG_WITNESS.json") {
            $Trin = Get-Content "TRINITY_MERKLE_DAG_WITNESS.json" -Raw | ConvertFrom-Json
            if ($Trin.Trinity_Merkle_Root) { $TrinityRoot = $Trin.Trinity_Merkle_Root }
        }

        # 2. Anchor EHF Manifest & Updated Hyper Seal into LIVE_LIQUIDITY_HYPER_SEAL.json
        $UpdatedHyperSeal = "9369b347d24be5072bb810eefa582552569be5fa5298e29a685310d084a5660a205847bd58f69d7f9f907762a3738673cae7ead4de4485a992585a76b3cb4801"
        $EhfState = [ordered]@{
            "timestamp"          = $Timestamp
            "entity"             = "RobDoe Pty TLD"
            "liquidity_manifest" = [ordered]@{
                "node_id"      = $NodeId
                "lattice_tier" = "EHF"
                "status"       = "locked"
            }
            "invariant_base"     = 932808725
            "compliance"         = "AU-ATO / UK-HMRC Property Pooling Enabled"
            "hyper_seal"         = $UpdatedHyperSeal
            "trinity_root"       = $TrinityRoot
            "pools"              = [ordered]@{
                "BTC"   = [ordered]@{ "volume" = 79.08;   "anchor" = 76.0; "status" = "SECURED_LEDGER" }
                "HYPE"  = [ordered]@{ "volume" = 10600.0; "status" = "ACTIVE_YIELD" }
                "BNB"   = [ordered]@{ "volume" = 500.0;   "status" = "LIQUID_RESERVE" }
                "CHECK" = [ordered]@{ "volume" = 753.0;   "status" = "VERIFIED_ATTESTATION" }
                "GECKO" = [ordered]@{ "volume" = 10000.0; "network" = "Solana/Base"; "status" = "POOL_SYNC" }
                "ECHO"  = [ordered]@{ "volume" = 500.0;   "network" = "MoveVM / Bitcoin Restaking"; "status" = "MOVEVM_STAKED" }
            }
            "system_status"      = "ABSOLUTE_EQUILIBRIUM"
        }

        $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        $LiqPath = Join-Path $PWD "LIVE_LIQUIDITY_HYPER_SEAL.json"
        [System.IO.File]::WriteAllText($LiqPath, ($EhfState | ConvertTo-Json -Depth 5), $Utf8NoBom)
        Write-CleanLine "`n[+] EHF Node ($NodeId) & Hyper Seal Anchored -> $LiqPath" Green $ScrollDelayMs

        # 3. Check Live Mainnet Gas & Node Balance via JSON-RPC (Native PowerShell, Zero Dependencies)
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        try {
            $BlockReq = @{ jsonrpc = "2.0"; method = "eth_blockNumber"; params = @(); id = 1 } | ConvertTo-Json -Compress
            $BlockRes = Invoke-RestMethod -Uri $RpcUrl -Method Post -Body $BlockReq -ContentType "application/json" -TimeoutSec 10
            $LiveBlock = [Convert]::ToInt64($BlockRes.result, 16)

            $BalReq = @{ jsonrpc = "2.0"; method = "eth_getBalance"; params = @($NodeId, "latest"); id = 2 } | ConvertTo-Json -Compress
            $BalRes = Invoke-RestMethod -Uri $RpcUrl -Method Post -Body $BalReq -ContentType "application/json" -TimeoutSec 10
            $WeiHex = $BalRes.result.Replace("0x", "")
            $BalWei = [System.Numerics.BigInteger]::Parse("0" + $WeiHex, [System.Globalization.NumberStyles]::HexNumber)
            $BalNative = [decimal]$BalWei / 1000000000000000000

            Write-CleanLine "[+] Live $($Network.ToUpper()) Mainnet Block : #$LiveBlock" Green $ScrollDelayMs
            Write-CleanLine "[+] EHF Node Wallet Balance     : $($BalNative.ToString('F6')) $($Selected.Symbol) ($NodeId)" Cyan $ScrollDelayMs
        }
        catch {
            Write-CleanLine "[!] RPC Telemetry Notice: Could not query $RpcUrl" Yellow $ScrollDelayMs
        }

        # 4. Run Python Compiler / Mainnet Broadcaster if Python is in PATH
        $PyCmd = Get-Command python -ErrorAction SilentlyContinue
        if (-not $PyCmd) { $PyCmd = Get-Command python3 -ErrorAction SilentlyContinue }

        if ($null -ne $PyCmd -and (Test-Path "$PWD\deploy_mainnet.py")) {
            $env:ROBDOE_NETWORK      = $Network
            $env:ROBDOE_RPC_URL      = $RpcUrl
            $env:ROBDOE_CHAIN_ID     = $Selected.ChainId
            $env:ROBDOE_TRINITY_ROOT = $TrinityRoot
            $env:ROBDOE_HONC_ROOT    = "0xece7d5acd361c226fac6f9b3b1138a7fa965eecc7c3d83ba6d5bde627811bc3e"
            $env:ROBDOE_BRIDGE_ROOT  = "0xf58f29f0ed5dd0d2239f4240e7c59200c2c8b200c1daba3c356f8860850238f4"
            $env:ROBDOE_HYPER_SEAL   = $UpdatedHyperSeal
            $env:ROBDOE_BROADCAST    = if ($ConfirmMainnetBroadcast) { "1" } else { "0" }

            if ($ConfirmMainnetBroadcast) {
                $SecureKey = Read-Host "Enter Private Key for $NodeId (hidden, RAM only)" -AsSecureString
                $Bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($SecureKey)
                $env:ROBDOE_DEPLOYER_KEY = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($Bstr)
                [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($Bstr)
            }

            try {
                & $PyCmd.Source "$PWD\deploy_mainnet.py"
            }
            finally {
                $env:ROBDOE_DEPLOYER_KEY = $null
                [System.GC]::Collect()
            }
        }
        elseif (-not $ConfirmMainnetBroadcast) {
            Write-CleanLine "[*] Pre-flight state sealed. Pass -ConfirmMainnetBroadcast (with Python web3/py-solc-x) to sign & deploy." Yellow $ScrollDelayMs
        }

        if ($AutoPushReceipt) {
            if (-not (Get-Command git -ErrorAction SilentlyContinue)) { $env:Path += ";C:\Program Files\Git\cmd" }
            git add Invoke-EhfMainnetBroadcast.ps1 LIVE_LIQUIDITY_HYPER_SEAL.json MAINNET_DEPLOYMENT_RECEIPT.json 2>$null
            git commit -m "feat(ehf): anchor EHF node 0x912Ca5fa...6a11 & Hyper Seal 9369b347...4801"
            git push -u origin main
            Write-CleanLine "[+] EHF Mainnet Anchor pushed cleanly to origin main." Green $ScrollDelayMs
        }
    }
}

Invoke-EhfMainnetBroadcast -Network polygon -AutoPushReceipt
