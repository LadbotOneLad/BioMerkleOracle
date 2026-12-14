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
    [string]$Source = "Amazon_KDP_Royalty",
    [string]$Marketplace = "Amazon.com.au / Amazon.co.uk / Amazon.com",
    [string]$Currency = "AUD",
    [decimal]$GrossAmount = 1000.00,
    [decimal]$WithholdingTax = 50.00,
    [decimal]$Expenses = 100.00,
    [decimal]$TaxReserveRate = 0.30,
    [decimal]$ReinvestRate = 0.15,
    [string]$ReferenceId = "KDP-CYCLE-001",
    [string]$Notes = "ATO 2026-27 and HMRC 2026-27 aligned KDP royalty allocation"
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

function Get-OptionalDecimal {
    param(
        [PSObject]$Obj,
        [string[]]$Names,
        [decimal]$Default = 0.0
    )
    foreach ($Name in $Names) {
        if ($null -ne $Obj -and ($Obj.PSObject.Properties.Name -contains $Name)) {
            $Val = $Obj.$Name
            if ($null -ne $Val -and -not [string]::IsNullOrWhiteSpace([string]$Val)) {
                return [decimal]$Val
            }
        }
    }
    return $Default
}

try {
    if (-not (Test-Path -LiteralPath $OracleDir -PathType Container)) {
        New-Item -ItemType Directory -Path $OracleDir -Force | Out-Null
    }

    $ProfilePath = Join-Path $OracleDir "kdp_ato_hmrc_profile.json"
    $ProfileObj = [PSCustomObject]@{
        schema_version        = "1.0.0"
        updated_utc           = (Get-Date).ToUniversalTime().ToString("o")
        default_currency      = $Currency
        marketplaces          = @("Amazon.com.au", "Amazon.co.uk", "Amazon.com")
        allocation_policy     = [PSCustomObject]@{
            tax_reserve_rate = $TaxReserveRate
            reinvest_rate    = $ReinvestRate
            sovereign_rate   = [math]::Round((1.0 - $TaxReserveRate - $ReinvestRate), 4)
        }
        ato_2026_27           = [PSCustomObject]@{
            authority          = "Australian Taxation Office"
            tax_year           = "2026-27"
            foreign_tax_relief = "Foreign Income Tax Offset (FITO) + Australia-UK DTA"
            resident_bands_aud = @(
                "0-18200:0%",
                "18201-45000:15%",
                "45001-135000:30%",
                "135001-190000:37%",
                "190001+:45%"
            )
        }
        hmrc_2026_27          = [PSCustomObject]@{
            authority           = "HM Revenue and Customs"
            tax_year            = "2026-27"
            personal_allowance  = "12570 GBP"
            treaty_alignment    = "Australia-UK Double Taxation Agreement (DTA)"
            taxable_bands_gbp   = @(
                "0-37700_over_allowance:20%",
                "37701-125140_over_allowance:40%",
                "125140+_over_allowance:45%"
            )
        }
    }
    Write-Lf -Path $ProfilePath -Content ($ProfileObj | ConvertTo-Json -Depth 5)
    $ProfileSha = Get-HexSha256 -Path $ProfilePath
    Write-Lf -Path "$ProfilePath.sha256" -Content "$ProfileSha  kdp_ato_hmrc_profile.json"

    $NetAfterCosts = [math]::Round(($GrossAmount - $WithholdingTax - $Expenses), 2)
    $TaxBucket = [math]::Round(([math]::Max(0, $NetAfterCosts) * $TaxReserveRate), 2)
    $ReinvestBucket = [math]::Round(([math]::Max(0, $NetAfterCosts) * $ReinvestRate), 2)
    $SovereignNet = [math]::Round(($NetAfterCosts - $TaxBucket - $ReinvestBucket), 2)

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
        marketplace      = $Marketplace
        reference_id     = $ReferenceId
        currency         = $Currency
        gross_amount     = $GrossAmount
        withholding_tax  = $WithholdingTax
        expenses         = $Expenses
        net_after_costs  = $NetAfterCosts
        tax_bucket       = $TaxBucket
        reinvest_bucket  = $ReinvestBucket
        sovereign_net    = $SovereignNet
        notes            = $Notes
        prev_entry_sha   = $PrevHash
    } | ConvertTo-Json -Compress

    $AllLines = @($ExistingLines) + @($Entry)
    Write-Lf -Path $LedgerPath -Content ($AllLines -join "`n")
    $LedgerSha = Get-HexSha256 -Path $LedgerPath
    Write-Lf -Path "$LedgerPath.sha256" -Content "$LedgerSha  kdp_ato_hmrc_ledger.jsonl"

    $TotGross = 0.0
    $TotWh = 0.0
    $TotExp = 0.0
    $TotNet = 0.0
    $TotTax = 0.0
    $TotReinv = 0.0
    $TotSov = 0.0

    foreach ($Line in $AllLines) {
        $Row = $Line | ConvertFrom-Json
        $g = Get-OptionalDecimal -Obj $Row -Names @("gross_amount") -Default 0.0
        $w = Get-OptionalDecimal -Obj $Row -Names @("withholding_tax") -Default 0.0
        $e = Get-OptionalDecimal -Obj $Row -Names @("expenses") -Default 0.0
        $n = Get-OptionalDecimal -Obj $Row -Names @("net_after_costs", "net_cash") -Default ($g - $w - $e)
        $t = Get-OptionalDecimal -Obj $Row -Names @("tax_bucket") -Default 0.0
        $r = Get-OptionalDecimal -Obj $Row -Names @("reinvest_bucket") -Default 0.0
        $s = Get-OptionalDecimal -Obj $Row -Names @("sovereign_net") -Default ($n - $t - $r)

        $TotGross += $g
        $TotWh += $w
        $TotExp += $e
        $TotNet += $n
        $TotTax += $t
        $TotReinv += $r
        $TotSov += $s
    }

    $SnapObj = [PSCustomObject]@{
        updated_utc          = (Get-Date).ToUniversalTime().ToString("o")
        currency             = $Currency
        entry_count          = $AllLines.Count
        total_gross          = [math]::Round([decimal]$TotGross, 2)
        total_withholding    = [math]::Round([decimal]$TotWh, 2)
        total_expenses       = [math]::Round([decimal]$TotExp, 2)
        total_net_after_cost = [math]::Round([decimal]$TotNet, 2)
        total_tax_reserve    = [math]::Round([decimal]$TotTax, 2)
        total_reinvest       = [math]::Round([decimal]$TotReinv, 2)
        total_sovereign_net  = [math]::Round([decimal]$TotSov, 2)
        profile_sha256       = $ProfileSha
        ledger_sha256        = $LedgerSha
    }
    Write-Lf -Path $SnapshotPath -Content ($SnapObj | ConvertTo-Json -Depth 4)
    $SnapSha = Get-HexSha256 -Path $SnapshotPath
    Write-Lf -Path "$SnapshotPath.sha256" -Content "$SnapSha  sovereign_wealth_snapshot.json"

    $ScriptFile = $MyInvocation.MyCommand.Path
    $ParseErrors = @()
    if (-not [string]::IsNullOrWhiteSpace($ScriptFile) -and (Test-Path -LiteralPath $ScriptFile -PathType Leaf)) {
        $Tokens = $null
        $ErrRef = $null
        [System.Management.Automation.Language.Parser]::ParseFile($ScriptFile, [ref]$Tokens, [ref]$ErrRef) | Out-Null
        if ($null -ne $ErrRef) { $ParseErrors = @($ErrRef) }
    }

    $Receipts = @("kdp_ato_hmrc_profile.json.sha256", "kdp_ato_hmrc_ledger.jsonl.sha256", "sovereign_wealth_snapshot.json.sha256") | ForEach-Object {
        $RecFile = Join-Path $OracleDir $_
        $Parts = ((Get-Content -Raw -LiteralPath $RecFile).Trim() -split "\s+", 2)
        $Exp = $Parts[0].ToUpperInvariant()
        $Tgt = Join-Path $OracleDir $Parts[1].Trim()
        $Act = Get-HexSha256 -Path $Tgt
        [PSCustomObject]@{
            Receipt = $_
            Target  = $Parts[1].Trim()
            Status  = $(if ($Act -eq $Exp) { "PASS" } else { "FAIL" })
            Digest  = $Exp
        }
    }

    $Receipts | Format-Table -AutoSize
    [PSCustomObject]@{
        ParseErrors       = $ParseErrors.Count
        Entries           = $AllLines.Count
        TotalTaxReserve   = [math]::Round([decimal]$TotTax, 2)
        TotalReinvest     = [math]::Round([decimal]$TotReinv, 2)
        TotalSovereignNet = [math]::Round([decimal]$TotSov, 2)
        ProfileSha256     = $ProfileSha
        LedgerSha256      = $LedgerSha
        SnapshotSha256    = $SnapSha
    } | Format-List
}
finally {
    $Sha256.Dispose()
}

