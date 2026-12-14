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
    [string]$DomainName = "aiagency101.xyo",
    [string]$OutputDir = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

if ([string]::IsNullOrWhiteSpace($OutputDir) -or -not (Test-Path -LiteralPath $OutputDir)) {
    $OutputDir = (Get-Location).Path
}

$Wallets = @(
    @{ Label = "Self-Custody #1"; Address = "0x84CA4aFC3F395ebc0b519680B546Cd604C9c2018" },
    @{ Label = "Self-Custody #2"; Address = "0xabf4e0A237E4632b1740fdBe118162aA33b4F5aD" },
    @{ Label = "Custody Lite   "; Address = "0x1AE2AF702063d304F8EBAC2153c91D79c62E381c" }
)

$Chains = @(
    @{ Name = "Ethereum"; Symbol = "ETH"; Rpc = ("https://" + "https://publicnode.com") },
    @{ Name = "Polygon "; Symbol = "POL"; Rpc = ("https://" + "https://publicnode.com") },
    @{ Name = "BNBChain"; Symbol = "BNB"; Rpc = ("https://" + "https://publicnode.com") },
    @{ Name = "Base    "; Symbol = "ETH"; Rpc = ("https://" + "https://publicnode.com") }
)

function Get-EvmNativeBalance {
    param([string]$RpcUrl, [string]$Address)
    try {
        $payload = @{
            jsonrpc = "2.0"
            method  = "eth_getBalance"
            params  = @($Address, "latest")
            id      = 1
        } | ConvertTo-Json -Compress

        $resp = Invoke-RestMethod -Uri $RpcUrl -Method Post -Body $payload -ContentType "application/json" -TimeoutSec 10
        if ($null -ne $resp -and $null -ne $resp.PSObject.Properties['result']) {
            $hexClean = $resp.result -replace '^0x', ''
            if ([string]::IsNullOrEmpty($hexClean)) { $hexClean = "0" }
            $wei = [System.Numerics.BigInteger]::Parse("0" + $hexClean, [System.Globalization.NumberStyles]::HexNumber)
            return [Math]::Round(([double]$wei / 1e18), 6)
        }
    } catch { }
    return -1.0
}

Write-Host "`n==========================================================================" -ForegroundColor Cyan
Write-Host "  ON-CHAIN MULTI-WALLET & WEB3 DOMAIN VERIFIER ($DomainName)" -ForegroundColor White
Write-Host "==========================================================================" -ForegroundColor Cyan

Write-Host "`n[1/2] Web3 Domain Resolution ($DomainName):" -ForegroundColor Yellow
$domainInfo = $null
try {
    $udUrl = "https://" + "https://unstoppabledomains.com" + $DomainName
    $udResp = Invoke-RestMethod -Uri $udUrl -Method Get -TimeoutSec 10
    if ($null -ne $udResp -and $null -ne $udResp.PSObject.Properties['name']) {
        $domainInfo = $udResp
        Write-Host "  Domain Name : $($udResp.name)" -ForegroundColor Green
        if ($null -ne $udResp.PSObject.Properties['attributes']) {
            foreach ($attr in $udResp.attributes) {
                if ($attr.trait_type -in @("tokenId", "owner", "registry", "ETH", "MATIC", "POL")) {
                    Write-Host ("  {0,-11} : {1}" -f $attr.trait_type, $attr.value) -ForegroundColor White
                }
            }
        }
    } else {
        Write-Host "  Domain not yet minted/indexed on public metadata API." -ForegroundColor Gray
    }
} catch {
    Write-Host "  Domain metadata query skipped: $($_.Exception.Message)" -ForegroundColor Gray
}

Write-Host "`n[2/2] Multi-Chain Public Wallet Balances:" -ForegroundColor Yellow
$results = New-Object 'System.Collections.Generic.List[object]'

foreach ($w in $Wallets) {
    Write-Host "`n  $($w.Label) : $($w.Address)" -ForegroundColor Cyan
    $balMap = [ordered]@{}
    foreach ($ch in $Chains) {
        $bal = Get-EvmNativeBalance -RpcUrl $ch.Rpc -Address $w.Address
        $balStr = if ($bal -ge 0) { "$bal $($ch.Symbol)" } else { "RPC_TIMEOUT" }
        $balMap[$ch.Name.Trim()] = $balStr
        Write-Host ("    - {0,-9} : {1}" -f $ch.Name, $balStr) -ForegroundColor White
    }
    $results.Add([ordered]@{
        label    = $w.Label.Trim()
        address  = $w.Address
        balances = $balMap
    })
}

$stamp = (Get-Date).ToUniversalTime().ToString("yyyyMMdd_HHmmssZ")
$outFile = Join-Path $OutputDir "ONCHAIN_WALLET_DOMAIN_CHECK_$stamp.json"

$report = [ordered]@{
    checked_at_utc = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    domain         = $DomainName
    domain_record  = $domainInfo
    wallets        = $results
}

$report | ConvertTo-Json -Depth 5 | Set-Content -Path $outFile -Encoding UTF8

Write-Host "`n==========================================================================" -ForegroundColor Cyan
Write-Host "  Verification Complete. Report saved to: $outFile" -ForegroundColor Green
Write-Host "==========================================================================`n" -ForegroundColor Cyan

