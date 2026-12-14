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
    [switch]$Push,
    [switch]$StrictAst,
    [string]$OracleDir = "C:\Users\xyoai\BioMerkleOracle",
    [string]$PkgDir = "C:\SPACE\deploy_package",
    [string]$BftState = "D5C6D15B44627F49101FC538E454640654047C1BC76EB98AC25C0EAAE05A5280",
    [string]$Currency = "AUD",
    [decimal]$GrossAmount = 1000.00,
    [decimal]$WithholdingTax = 50.00,
    [decimal]$Expenses = 100.00,
    [decimal]$TaxReserveRate = 0.30,
    [decimal]$ReinvestRate = 0.15,
    [string]$ReferenceId = "KDP-PRO-CYCLE"
)

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$BundlePath = Join-Path $env:TEMP "BioMerkleOracle_HEAD.bundle"
$BundleShaPath = "$BundlePath.sha256"
$Utf8 = New-Object System.Text.UTF8Encoding($false)
$Sha256 = [System.Security.Cryptography.SHA256]::Create()

function Get-HexSha256 {
    param([string]$Path)
    $Bytes = [System.IO.File]::ReadAllBytes($Path)
    return ([System.BitConverter]::ToString($Sha256.ComputeHash($Bytes)) -replace "-", "")
}

function Write-Utf8Lf {
    param([string]$Path, [string]$Text)
    $Norm = ($Text -replace "`r`n", "`n").TrimEnd("`n") + "`n"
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

    # 1. AST syntax scan across PowerShell scripts in OracleDir
    $AstAudit = Get-ChildItem -LiteralPath $OracleDir -Filter "*.ps1" -File | ForEach-Object {
        $Tokens = $null
        $Errs = $null
        [System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$Tokens, [ref]$Errs) | Out-Null
        $ErrCount = if ($null -eq $Errs) { 0 } else { @($Errs).Count }
        [PSCustomObject]@{ Script = $_.Name; ParseErrors = $ErrCount }
    }
    $BadScripts = @($AstAudit | Where-Object { $_.ParseErrors -gt 0 })
    if ($StrictAst -and $BadScripts.Count -gt 0) {
        throw "StrictAst failed on: $(($BadScripts.Script -join ', '))"
    }

    # 2. Build & seal ATO/HMRC (2026-27) + Amazon KDP wealth ledger & snapshot
    $ProfilePath = Join-Path $OracleDir "kdp_ato_hmrc_profile.json"
    $ProfileObj = [PSCustomObject]@{
        schema_version    = "1.0.0"
        updated_utc       = (Get-Date).ToUniversalTime().ToString("o")
        default_currency  = $Currency
        marketplaces      = @("Amazon.com.au", "Amazon.co.uk", "Amazon.com")
        allocation_policy = [PSCustomObject]@{
            tax_reserve_rate = $TaxReserveRate
            reinvest_rate    = $ReinvestRate
            sovereign_rate   = [math]::Round((1.0 - $TaxReserveRate - $ReinvestRate), 4)
        }
        ato_2026_27       = [PSCustomObject]@{
            authority          = "Australian Taxation Office"
            tax_year           = "2026-27"
            foreign_tax_relief = "Foreign Income Tax Offset (FITO) + Australia-UK DTA"
            resident_bands_aud = @("0-18200:0%", "18201-45000:15%", "45001-135000:30%", "135001-190000:37%", "190001+:45%")
        }
        hmrc_2026_27      = [PSCustomObject]@{
            authority          = "HM Revenue and Customs"
            tax_year           = "2026-27"
            personal_allowance = "12570 GBP"
            treaty_alignment   = "Australia-UK Double Taxation Agreement (DTA)"
            taxable_bands_gbp  = @("0-37700_over_allowance:20%", "37701-125140_over_allowance:40%", "125140+_over_allowance:45%")
        }
    }
    Write-Utf8Lf -Path $ProfilePath -Text ($ProfileObj | ConvertTo-Json -Depth 5)
    $ProfileSha = Get-HexSha256 -Path $ProfilePath
    Write-Utf8Lf -Path "$ProfilePath.sha256" -Text "$ProfileSha  kdp_ato_hmrc_profile.json"

    $NetAfterCosts = [math]::Round(($GrossAmount - $WithholdingTax - $Expenses), 2)
    $TaxBucket = [math]::Round(([math]::Max(0, $NetAfterCosts) * $TaxReserveRate), 2)
    $ReinvestBucket = [math]::Round(([math]::Max(0, $NetAfterCosts) * $ReinvestRate), 2)
    $SovereignNet = [math]::Round(($NetAfterCosts - $TaxBucket - $ReinvestBucket), 2)

    $LedgerPath = Join-Path $OracleDir "kdp_ato_hmrc_ledger.jsonl"
    $SnapshotPath = Join-Path $OracleDir "sovereign_wealth_snapshot.json"

    $PrevLedgerHash = "GENESIS"
    $ExistingLedgerLines = @()
    if (Test-Path -LiteralPath $LedgerPath -PathType Leaf) {
        $ExistingLedgerLines = @((([System.IO.File]::ReadAllText($LedgerPath) -replace "`r`n", "`n").TrimEnd("`n") -split "`n") | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        if ($ExistingLedgerLines.Count -gt 0) {
            $LastBytes = $Utf8.GetBytes($ExistingLedgerLines[-1])
            $PrevLedgerHash = ([System.BitConverter]::ToString($Sha256.ComputeHash($LastBytes)) -replace "-", "")
        }
    }

    $LedgerEntry = [PSCustomObject]@{
        utc             = (Get-Date).ToUniversalTime().ToString("o")
        source          = "Amazon_KDP_Royalty"
        reference_id    = $ReferenceId
        currency        = $Currency
        gross_amount    = $GrossAmount
        withholding_tax = $WithholdingTax
        expenses        = $Expenses
        net_after_costs = $NetAfterCosts
        tax_bucket      = $TaxBucket
        reinvest_bucket = $ReinvestBucket
        sovereign_net   = $SovereignNet
        prev_entry_sha  = $PrevLedgerHash
    } | ConvertTo-Json -Compress

    $AllLedgerLines = @($ExistingLedgerLines) + @($LedgerEntry)
    Write-Utf8Lf -Path $LedgerPath -Text ($AllLedgerLines -join "`n")
    $LedgerSha = Get-HexSha256 -Path $LedgerPath
    Write-Utf8Lf -Path "$LedgerPath.sha256" -Text "$LedgerSha  kdp_ato_hmrc_ledger.jsonl"

    $TotGross = 0.0; $TotWh = 0.0; $TotExp = 0.0; $TotNet = 0.0; $TotTax = 0.0; $TotReinv = 0.0; $TotSov = 0.0
    foreach ($Line in $AllLedgerLines) {
        $Row = $Line | ConvertFrom-Json
        $g = Get-OptionalDecimal -Obj $Row -Names @("gross_amount") -Default 0.0
        $w = Get-OptionalDecimal -Obj $Row -Names @("withholding_tax") -Default 0.0
        $e = Get-OptionalDecimal -Obj $Row -Names @("expenses") -Default 0.0
        $n = Get-OptionalDecimal -Obj $Row -Names @("net_after_costs", "net_cash") -Default ($g - $w - $e)
        $t = Get-OptionalDecimal -Obj $Row -Names @("tax_bucket") -Default 0.0
        $r = Get-OptionalDecimal -Obj $Row -Names @("reinvest_bucket") -Default 0.0
        $s = Get-OptionalDecimal -Obj $Row -Names @("sovereign_net") -Default ($n - $t - $r)
        $TotGross += $g; $TotWh += $w; $TotExp += $e; $TotNet += $n; $TotTax += $t; $TotReinv += $r; $TotSov += $s
    }

    $SnapObj = [PSCustomObject]@{
        updated_utc          = (Get-Date).ToUniversalTime().ToString("o")
        currency             = $Currency
        entry_count          = $AllLedgerLines.Count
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
    Write-Utf8Lf -Path $SnapshotPath -Text ($SnapObj | ConvertTo-Json -Depth 4)
    $SnapSha = Get-HexSha256 -Path $SnapshotPath
    Write-Utf8Lf -Path "$SnapshotPath.sha256" -Text "$SnapSha  sovereign_wealth_snapshot.json"

    # 3. Normalize lt56-baseline.json in deploy package repo
    $PkgHead = "NONE"
    $BaseHash = "MISSING"
    if (Test-Path -LiteralPath $PkgDir -PathType Container) {
        $BaseFile = Join-Path $PkgDir "lt56-baseline.json"
        if (Test-Path -LiteralPath $BaseFile -PathType Leaf) {
            Write-Utf8Lf -Path $BaseFile -Text ([System.IO.File]::ReadAllText($BaseFile))
            $BaseHash = Get-HexSha256 -Path $BaseFile
            Write-Utf8Lf -Path "$BaseFile.sha256" -Text "$BaseHash  lt56-baseline.json"
        }
        Push-Location $PkgDir
        try {
            $Prev = $ErrorActionPreference; $ErrorActionPreference = "Continue"
            try {
                git add -- lt56-baseline.json lt56-baseline.json.sha256 2>$null
                if (@(git diff --cached --name-only).Count -gt 0) {
                    git commit -m "chore(baseline): normalize lt56-baseline.json and refresh sha256" -- lt56-baseline.json lt56-baseline.json.sha256
                }
            }
            finally { $ErrorActionPreference = $Prev }
            $PkgHead = (git rev-parse HEAD).Trim()
        }
        finally { Pop-Location }
    }

    # 4. Seal witnesses, roothash_seal.json, annotated tag, offline bundle, and chained audit log
    Push-Location $OracleDir
    try {
        $Prev = $ErrorActionPreference; $ErrorActionPreference = "Continue"
        try { git fetch origin --tags 2>$null } finally { $ErrorActionPreference = $Prev }

        foreach ($Artifact in @("trinity_witness_mint.json", "slip_payload.json")) {
            $ArtPath = Join-Path $OracleDir $Artifact
            if (Test-Path -LiteralPath $ArtPath -PathType Leaf) {
                $AH = Get-HexSha256 -Path $ArtPath
                Write-Utf8Lf -Path "$ArtPath.sha256" -Text "$AH  $Artifact"
                git add -- $Artifact "$Artifact.sha256"
                if (@(git diff --cached --name-only).Count -gt 0) {
                    git commit -m "chore(receipt): seal $Artifact receipt" -- $Artifact "$Artifact.sha256"
                }
            }
        }

        $WorkHead = (git rev-parse HEAD).Trim()
        $Files = @(
            "evm_live_snapshot.json",
            "evm_live_snapshot.json.sha256",
            "magnetic_field_proof.json",
            "magnetic_field_proof.json.sha256",
            "bom_satellite_witness.json",
            "bom_satellite_witness.json.sha256",
            "trinity_witness_mint.json",
            "trinity_witness_mint.json.sha256",
            "atmospheric_conversion_witness.json",
            "evm_audit_chain.jsonl",
            ".oracle",
            "slip_payload.json",
            "slip_payload.json.sha256",
            "kdp_ato_hmrc_profile.json",
            "kdp_ato_hmrc_profile.json.sha256",
            "kdp_ato_hmrc_ledger.jsonl",
            "kdp_ato_hmrc_ledger.jsonl.sha256",
            "sovereign_wealth_snapshot.json",
            "sovereign_wealth_snapshot.json.sha256"
        )
        $Rows = @()
        $Lines = @("HEAD:$WorkHead", "BFT_STATE:$BftState", "PKG_HEAD:$PkgHead", "LT56_BASELINE_SHA256:$BaseHash")
        foreach ($F in $Files) {
            $P = Join-Path $OracleDir $F
            if (Test-Path -LiteralPath $P -PathType Leaf) {
                $H = Get-HexSha256 -Path $P
                $Rows += [PSCustomObject]@{ path = $F; sha256 = $H }
                $Lines += "${F}:$H"
            }
        }

        $RootBytes = $Utf8.GetBytes((($Lines -join "`n") + "`n"))
        $Root = ([System.BitConverter]::ToString($Sha256.ComputeHash($RootBytes)) -replace "-", "")
        $SealObj = [PSCustomObject]@{
            sealed_utc           = (Get-Date).ToUniversalTime().ToString("o")
            repo_dir             = $OracleDir
            head_commit          = $WorkHead
            bft_state_sha256     = $BftState
            deploy_package_dir   = $PkgDir
            deploy_package_head  = $PkgHead
            lt56_baseline_sha256 = $BaseHash
            quantum_scale        = [PSCustomObject]@{ ratio = "1/7200"; day_seconds = 86400; slip_seconds = 12; arcmin_drift = 3 }
            artifact_count       = $Rows.Count
            roothash             = $Root
            artifacts            = $Rows
        }

        $OutJson = Join-Path $OracleDir "roothash_seal.json"
        $OutSha = "$OutJson.sha256"
        Write-Utf8Lf -Path $OutJson -Text ($SealObj | ConvertTo-Json -Depth 6)
        $SealHash = Get-HexSha256 -Path $OutJson
        Write-Utf8Lf -Path $OutSha -Text "$SealHash  roothash_seal.json"

        git add -- roothash_seal.json roothash_seal.json.sha256
        if (@(git diff --cached --name-only).Count -gt 0) {
            git commit -m "chore(seal): bind roothash $Root" -- roothash_seal.json roothash_seal.json.sha256
        }

        $FinalHead = (git rev-parse HEAD).Trim()
        $RootTag = "roothash-" + $Root.Substring(0, 12).ToLowerInvariant()
        if (@(git tag -l $RootTag).Count -eq 0) {
            git tag -a $RootTag $FinalHead -m "Sealed roothash $Root at commit $FinalHead"
        }

        git bundle create $BundlePath --all
        git bundle verify $BundlePath
        $BundleHash = Get-HexSha256 -Path $BundlePath
        Write-Utf8Lf -Path $BundleShaPath -Text "$BundleHash  BioMerkleOracle_HEAD.bundle"

        $ChainPath = Join-Path $OracleDir "evm_audit_chain.jsonl"
        $PrevChainHash = "GENESIS"
        $ExistingChain = @()
        if (Test-Path -LiteralPath $ChainPath -PathType Leaf) {
            $ExistingChain = @((([System.IO.File]::ReadAllText($ChainPath) -replace "`r`n", "`n").TrimEnd("`n") -split "`n") | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
            if ($ExistingChain.Count -gt 0) {
                $LastBytes = $Utf8.GetBytes($ExistingChain[-1])
                $PrevChainHash = ([System.BitConverter]::ToString($Sha256.ComputeHash($LastBytes)) -replace "-", "")
            }
        }

        $Entry = [PSCustomObject]@{
            utc            = (Get-Date).ToUniversalTime().ToString("o")
            event          = "all_sovereign_pro_cycle"
            head_commit    = $FinalHead
            roothash       = $Root
            seal_sha256    = $SealHash
            ledger_sha256  = $LedgerSha
            bundle_sha256  = $BundleHash
            prev_entry_sha = $PrevChainHash
            pushed         = [bool]$Push
        } | ConvertTo-Json -Compress

        Write-Utf8Lf -Path $ChainPath -Text ((@($ExistingChain) + @($Entry)) -join "`n")

        if ($Push) {
            $Prev = $ErrorActionPreference; $ErrorActionPreference = "Continue"
            try {
                git push origin main
                git push origin $RootTag
            }
            finally { $ErrorActionPreference = $Prev }
        }

        $Receipts = @()
        foreach ($Dir in @($OracleDir, $PkgDir)) {
            if (Test-Path -LiteralPath $Dir -PathType Container) {
                Get-ChildItem -LiteralPath $Dir -Filter "*.sha256" -File | ForEach-Object {
                    $Parts = ((Get-Content -Raw -LiteralPath $_.FullName).Trim() -split "\s+", 2)
                    $Exp = $Parts[0].ToUpperInvariant()
                    $Rel = if ($Parts.Count -gt 1 -and -not [string]::IsNullOrWhiteSpace($Parts[1])) { $Parts[1].Trim() } else { $_.BaseName }
                    $Target = Join-Path $Dir $Rel
                    $Status = if (-not (Test-Path -LiteralPath $Target -PathType Leaf)) { "MISSING" }
                              elseif ((Get-HexSha256 -Path $Target) -eq $Exp) { "PASS" }
                              else { "FAIL" }
                    $Receipts += [PSCustomObject]@{ Repo = Split-Path -Leaf $Dir; Receipt = $_.Name; Target = $Rel; Status = $Status; Digest = $Exp }
                }
            }
        }

        Write-Host "=== SCRIPT AST AUDIT ===" -ForegroundColor Cyan
        $AstAudit | Format-Table -AutoSize
        Write-Host "=== RECEIPT AUDIT ===" -ForegroundColor Cyan
        $Receipts | Format-Table -AutoSize
        Write-Host "=== GIT FSCK --STRICT ===" -ForegroundColor Cyan
        git fsck --strict

        [PSCustomObject]@{
            FinalCommit  = $FinalHead
            RootTag      = $RootTag
            RootHash     = $Root
            SealSha256   = $SealHash
            LedgerSha256 = $LedgerSha
            BundleSha256 = $BundleHash
            Pushed       = [bool]$Push
        } | Format-List
    }
    finally { Pop-Location }
}
finally { $Sha256.Dispose() }

