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
[CmdletBinding()]
param(
    [string]$EthAddress = "",
    [string]$BtcAddress = "",
    [string]$SolAddress = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Host "`n==========================================================================" -ForegroundColor Cyan
Write-Host "  PUBLIC BLOCKCHAIN RPC BALANCE VERIFIER (READ-ONLY)" -ForegroundColor White
Write-Host "==========================================================================" -ForegroundColor Cyan

if ([string]::IsNullOrWhiteSpace($EthAddress) -and [string]::IsNullOrWhiteSpace($BtcAddress) -and [string]::IsNullOrWhiteSpace($SolAddress)) {
    Write-Host "Enter any public wallet address to query live on-chain state (press Enter to skip):" -ForegroundColor Yellow
    $EthAddress = Read-Host "  Ethereum / EVM Address (0x...)"
    $BtcAddress = Read-Host "  Bitcoin Address (bc1... / 1... / 3...)"
    $SolAddress = Read-Host "  Solana Address (Base58)"
}

# 1. Ethereum / EVM Mainnet JSON-RPC (eth_getBalance)
if (-not [string]::IsNullOrWhiteSpace($EthAddress)) {
    $EthAddress = $EthAddress.Trim()
    try {
        $rpcUrl = "https://publicnode.com"
        $payload = @{
            jsonrpc = "2.0"
            method  = "eth_getBalance"
            params  = @($EthAddress, "latest")
            id      = 1
        } | ConvertTo-Json -Compress

        $resp = Invoke-RestMethod -Uri $rpcUrl -Method Post -Body $payload -ContentType "application/json" -TimeoutSec 10
        if ($null -ne $resp.result) {
            $hexClean = $resp.result -replace '^0x', ''
            if ([string]::IsNullOrEmpty($hexClean)) { $hexClean = "0" }
            $wei = [System.Numerics.BigInteger]::Parse("0" + $hexClean, [System.Globalization.NumberStyles]::HexNumber)
            $ethWhole = [double]$wei / 1e18
            Write-Host "`n[Ethereum Mainnet]" -ForegroundColor Green
            Write-Host "  Address : $EthAddress" -ForegroundColor Gray
            Write-Host "  Balance : $ethWhole ETH ($wei Wei)" -ForegroundColor White
        } else {
            Write-Host "`n[Ethereum Mainnet] RPC Error: $($resp.error.message)" -ForegroundColor Red
        }
    } catch {
        Write-Host "`n[Ethereum Mainnet] Query failed: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# 2. Bitcoin Mainnet API (Mempool.space UTXO Sum)
if (-not [string]::IsNullOrWhiteSpace($BtcAddress)) {
    $BtcAddress = $BtcAddress.Trim()
    try {
        $btcUrl = "https://mempool.space"
        $btcResp = Invoke-RestMethod -Uri $btcUrl -Method Get -TimeoutSec 10
        $funded = [int64]$btcResp.chain_stats.funded_txo_sum
        $spent  = [int64]$btcResp.chain_stats.spent_txo_sum
        $sats   = $funded - $spent
        $btcVal = [double]$sats / 1e8
        Write-Host "`n[Bitcoin Mainnet]" -ForegroundColor Yellow
        Write-Host "  Address : $BtcAddress" -ForegroundColor Gray
        Write-Host "  Balance : $btcVal BTC ($sats satoshis)" -ForegroundColor White
    } catch {
        Write-Host "`n[Bitcoin Mainnet] Query failed: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# 3. Solana Mainnet-Beta JSON-RPC (getBalance)
if (-not [string]::IsNullOrWhiteSpace($SolAddress)) {
    $SolAddress = $SolAddress.Trim()
    try {
        $solUrl = "https://solana.com"
        $solPayload = @{
            jsonrpc = "2.0"
            id      = 1
            method  = "getBalance"
            params  = @($SolAddress)
        } | ConvertTo-Json -Compress

        $solResp = Invoke-RestMethod -Uri $solUrl -Method Post -Body $solPayload -ContentType "application/json" -TimeoutSec 10
        if ($null -ne $solResp.result) {
            $lamports = [int64]$solResp.result.value
            $solVal = [double]$lamports / 1e9
            Write-Host "`n[Solana Mainnet]" -ForegroundColor Magenta
            Write-Host "  Address : $SolAddress" -ForegroundColor Gray
            Write-Host "  Balance : $solVal SOL ($lamports lamports)" -ForegroundColor White
        } else {
            Write-Host "`n[Solana Mainnet] RPC Error: $($solResp.error.message)" -ForegroundColor Red
        }
    } catch {
        Write-Host "`n[Solana Mainnet] Query failed: $($_.Exception.Message)" -ForegroundColor Red
    }
}

Write-Host "`n==========================================================================`n" -ForegroundColor Cyan

