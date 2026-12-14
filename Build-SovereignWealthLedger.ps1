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
    [string]$OracleDir = "C:\Users\xyoai\BioMerkleOracle",
    [string]$Source = "Amazon_KDP",
    [string]$Currency = "AUD",
    [decimal]$GrossAmount = 0.00,
    [decimal]$WithholdingTax = 0.00,
    [decimal]$Expenses = 0.00,
    [decimal]$TaxReserveRate = 0.30,
    [string]$JurisdictionNote = "ATO_2026_27_AND_HMRC_2026_27_ALIGNED",
    [string]$ReferenceId = "MANUAL-BASELINE"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$Utf8 = New-Object System.Text.UTF8Encoding($false)
$Sha256 = [System.Security.Cryptography.SHA256]::Create()

function Get-HexSha256 {
    param([string]$Path)
    $Bytes = [System.IO.File]::ReadAllBytes($Path)
    return ([System.BitConverter]::ToString($Sha256.ComputeHash($Bytes)) -replace "-", "")
}

function Write-Lf {
    param([string]$Path, [string]$Content)
    $Norm = ($Content -replace "`r`n", "`n").TrimEnd("`n") + "`n"
    [System.IO.File]::WriteAllText($Path, $Norm, $Utf8)
}

try {
    $NetCash = [math]::Round(($GrossAmount - $WithholdingTax - $Expenses), 2)
    $TaxBucket = [math]::Round(([math]::Max(0, $NetCash) * $TaxReserveRate), 2)
    $SovereignNet = [math]::Round(($NetCash - $TaxBucket), 2)

    $LedgerPath = Join-Path $OracleDir "kdp_ato_hmrc_ledger.jsonl"
    $SnapshotPath = Join-Path $OracleDir "sovereign_wealth_snapshot.json"

    $PrevHash = "GENESIS"
    $ExistingLines = @()
    if (Test-Path -LiteralPath $LedgerPath -PathType Leaf) {
        $ExistingLines = @((([System.IO.File]::ReadAllText($LedgerPath) -replace "`r`n", "`n").TrimEnd("`n") -split "`n") | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        if ($ExistingLines.Count -gt 0) {
            $LastBytes = $Utf8.GetBytes($ExistingLines[-1])
            $PrevHash = ([System.BitConverter]::ToString($Sha256.ComputeHash($LastBytes)) -replace "-", "")
        }
    }

    $Entry = [PSCustomObject]@{
        utc              = (Get-Date).ToUniversalTime().ToString("o")
        source           = $Source
        reference_id     = $ReferenceId
        currency         = $Currency
        gross_amount     = $GrossAmount
        withholding_tax  = $WithholdingTax
        expenses         = $Expenses
        net_cash         = $NetCash
        tax_reserve_rate = $TaxReserveRate
        tax_bucket       = $TaxBucket
        sovereign_net    = $SovereignNet
        jurisdiction     = $JurisdictionNote
        prev_entry_sha   = $PrevHash
    } | ConvertTo-Json -Compress

    $AllLines = @($ExistingLines) + @($Entry)
    Write-Lf -Path $LedgerPath -Content ($AllLines -join "`n")

    $TotalGross = 0.0
    $TotalWithholding = 0.0
    $TotalExpenses = 0.0
    $TotalTaxBucket = 0.0
    $TotalSovereignNet = 0.0

    foreach ($Line in $AllLines) {
        $Obj = $Line | ConvertFrom-Json
        $TotalGross += [decimal]$Obj.gross_amount
        $TotalWithholding += [decimal]$Obj.withholding_tax
        $TotalExpenses += [decimal]$Obj.expenses
        $TotalTaxBucket += [decimal]$Obj.tax_bucket
        $TotalSovereignNet += [decimal]$Obj.sovereign_net
    }

    $LedgerSha = Get-HexSha256 -Path $LedgerPath
    Write-Lf -Path "$LedgerPath.sha256" -Content "$LedgerSha  kdp_ato_hmrc_ledger.jsonl"

    $Snap = [PSCustomObject]@{
        updated_utc            = (Get-Date).ToUniversalTime().ToString("o")
        currency               = $Currency
        entry_count            = $AllLines.Count
        total_gross            = [math]::Round([decimal]$TotalGross, 2)
        total_withholding_tax  = [math]::Round([decimal]$TotalWithholding, 2)
        total_expenses         = [math]::Round([decimal]$TotalExpenses, 2)
        total_tax_reserve      = [math]::Round([decimal]$TotalTaxBucket, 2)
        total_sovereign_net    = [math]::Round([decimal]$TotalSovereignNet, 2)
        ledger_sha256          = $LedgerSha
        ato_2026_27_brackets   = @("0-18200:0%", "18201-45000:15%", "45001-135000:30%", "135001-190000:37%", "190001+:45%")
        hmrc_2026_27_allowance = "12570 GBP (Basic 20%, Higher 40%, Additional 45%)"
    } | ConvertTo-Json -Depth 4

    Write-Lf -Path $SnapshotPath -Content $Snap
    $SnapSha = Get-HexSha256 -Path $SnapshotPath
    Write-Lf -Path "$SnapshotPath.sha256" -Content "$SnapSha  sovereign_wealth_snapshot.json"

    [PSCustomObject]@{
        Entries           = $AllLines.Count
        TotalGross        = [math]::Round([decimal]$TotalGross, 2)
        TotalTaxReserve   = [math]::Round([decimal]$TotalTaxBucket, 2)
        TotalSovereignNet  = [math]::Round([decimal]$TotalSovereignNet, 2)
        LedgerSha256      = $LedgerSha
        SnapshotSha256    = $SnapSha
    } | Format-List
}
finally {
    $Sha256.Dispose()
}

