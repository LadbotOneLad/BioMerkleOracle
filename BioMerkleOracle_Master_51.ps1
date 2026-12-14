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
    [string]$PackageDir = "C:\SPACE\deploy_package",
    [string]$BundlePath = (Join-Path $env:TEMP "BioMerkleOracle_HEAD.bundle"),
    [switch]$LockReceipts,
    [switch]$RebuildBundle,
    [switch]$CommitAndPush,
    [string]$CommitMessage = "chore(seal): master PowerShell 5.1 seal and receipt lock",
    [string]$RemoteName = "origin",
    [string]$BranchName = "main",
    [string]$LogAssetId = "",
    [string]$LogDescription = "Realized liquidation disposition with KDP batch reinvestment",
    [double]$GrossProceeds = 0.0,
    [double]$FeesCosts = 0.0,
    [double]$CostBasis = 0.0,
    [double]$TaxReserveRate = 0.20,
    [double]$ReinvestShare = 0.50
)

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$Script:Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Write-Utf8Lf {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Content
    )
    $Normalized = ($Content -replace "`r`n", "`n").TrimEnd("`n") + "`n"
    [System.IO.File]::WriteAllText($Path, $Normalized, $Script:Utf8NoBom)
}

function Get-Sha256Upper {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$FilePath
    )
    $Sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $Bytes = [System.IO.File]::ReadAllBytes($FilePath)
        return ([System.BitConverter]::ToString($Sha.ComputeHash($Bytes)) -replace "-", "")
    }
    finally {
        $Sha.Dispose()
    }
}

function Get-SafeNumber {
    [CmdletBinding()]
    param(
        [object]$InputObject,
        [Parameter(Mandatory = $true)][string]$PropertyName,
        [double]$DefaultValue = 0.0
    )
    if ($null -eq $InputObject) {
        return $DefaultValue
    }
    $Prop = $InputObject.PSObject.Properties[$PropertyName]
    if ($null -eq $Prop -or $null -eq $Prop.Value -or [string]::IsNullOrWhiteSpace([string]$Prop.Value)) {
        return $DefaultValue
    }
    return [double]$Prop.Value
}

function Invoke-AstGate {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string[]]$TargetDirs
    )
    $AstFailures = New-Object System.Collections.Generic.List[object]
    $CheckedCount = 0

    foreach ($Dir in $TargetDirs) {
        if (-not (Test-Path -LiteralPath $Dir -PathType Container)) { continue }
        $Files = @(Get-ChildItem -LiteralPath $Dir -Filter "*.ps1" -File -Recurse)
        foreach ($File in $Files) {
            $CheckedCount += 1
            $Tokens = $null
            $ParseErrors = $null
            [void][System.Management.Automation.Language.Parser]::ParseFile(
                $File.FullName,
                [ref]$Tokens,
                [ref]$ParseErrors
            )
            if ($null -ne $ParseErrors -and @($ParseErrors).Count -gt 0) {
                foreach ($ErrItem in $ParseErrors) {
                    $AstFailures.Add([PSCustomObject]@{
                        File    = $File.FullName
                        Line    = $ErrItem.Extent.StartLineNumber
                        Message = $ErrItem.Message
                    })
                }
            }
        }
    }

    Write-Host ("AST Gate: {0} .ps1 file(s) scanned, {1} parse error(s)." -f $CheckedCount, $AstFailures.Count) -ForegroundColor Cyan
    if ($AstFailures.Count -gt 0) {
        $AstFailures | Format-Table -AutoSize
        throw "AST gate failed with $($AstFailures.Count) error(s)."
    }
}

function Update-LiquidationState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$BaseDir,
        [string]$AssetId,
        [string]$Description,
        [double]$Gross,
        [double]$Fees,
        [double]$Basis,
        [double]$TaxRate,
        [double]$ReinvestRatio
    )
    $LedgerFile = Join-Path $BaseDir "liquidation_ledger.jsonl"
    $SnapFile   = Join-Path $BaseDir "liquidation_snapshot.json"
    $BatchFile  = Join-Path $BaseDir "kdp_bulk_batches.jsonl"

    $Lines = @()
    if (Test-Path -LiteralPath $LedgerFile -PathType Leaf) {
        $RawLedger = ([System.IO.File]::ReadAllText($LedgerFile) -replace "`r`n", "`n").TrimEnd("`n")
        if (-not [string]::IsNullOrWhiteSpace($RawLedger)) {
            $Lines = @($RawLedger -split "`n" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        }
    }

    if (-not [string]::IsNullOrWhiteSpace($AssetId)) {
        $AlreadyPresent = $false
        foreach ($ExistingLine in $Lines) {
            $ExistingObj = $ExistingLine | ConvertFrom-Json
            $AssetProp = $ExistingObj.PSObject.Properties["asset_id"]
            if ($null -ne $AssetProp -and ([string]$AssetProp.Value) -eq $AssetId) {
                $AlreadyPresent = $true
                break
            }
        }

        if (-not $AlreadyPresent) {
            $NetCash = [math]::Round(($Gross - $Fees), 2)
            $Gain = [math]::Round(($NetCash - $Basis), 2)
            $GainPositive = $Gain
            if ($GainPositive -lt 0.0) { $GainPositive = 0.0 }
            $TaxEst = [math]::Round(($GainPositive * $TaxRate), 2)
            $AfterTax = $NetCash - $TaxEst
            if ($AfterTax -lt 0.0) { $AfterTax = 0.0 }
            $ReinvestAmt = [math]::Round(($AfterTax * $ReinvestRatio), 2)
            $RetainedAmt = [math]::Round(($AfterTax - $ReinvestAmt), 2)

            $NewRow = [PSCustomObject]@{
                utc                = (Get-Date).ToUniversalTime().ToString("o")
                event              = "liquidation_proceeds_multiplied"
                asset_id           = $AssetId
                category           = "liquidation_disposition"
                description        = $Description
                currency           = "AUD"
                gross_proceeds     = [math]::Round($Gross, 2)
                fees_costs         = [math]::Round($Fees, 2)
                net_cash           = $NetCash
                cost_basis         = [math]::Round($Basis, 2)
                realized_gain      = $Gain
                tax_reserve_est    = $TaxEst
                reinvest_amount    = $ReinvestAmt
                retained_cash      = $RetainedAmt
                external_witnesses = @("ato.gov.au", "royal.uk")
            } | ConvertTo-Json -Compress

            $Lines = @($Lines) + @($NewRow)
            Write-Utf8Lf -Path $LedgerFile -Content ($Lines -join "`n")
        }
    }

    $GrossTotal = 0.0; $FeesTotal = 0.0; $NetTotal = 0.0; $BasisTotal = 0.0
    $GainTotal = 0.0; $TaxTotal = 0.0; $ReinvestTotal = 0.0; $RetainedTotal = 0.0

    foreach ($Line in $Lines) {
        $Item = $Line | ConvertFrom-Json
        $GrossTotal    += (Get-SafeNumber -InputObject $Item -PropertyName "gross_proceeds")
        $FeesTotal     += (Get-SafeNumber -InputObject $Item -PropertyName "fees_costs")
        $NetTotal      += (Get-SafeNumber -InputObject $Item -PropertyName "net_cash")
        $BasisTotal    += (Get-SafeNumber -InputObject $Item -PropertyName "cost_basis")
        $GainTotal     += (Get-SafeNumber -InputObject $Item -PropertyName "realized_gain")
        $TaxTotal      += (Get-SafeNumber -InputObject $Item -PropertyName "tax_reserve_est")
        $ReinvestTotal += (Get-SafeNumber -InputObject $Item -PropertyName "reinvest_amount")
        $RetainedTotal += (Get-SafeNumber -InputObject $Item -PropertyName "retained_cash")
    }

    $KdpRoyaltiesTotal = 0.0
    if (Test-Path -LiteralPath $BatchFile -PathType Leaf) {
        $RawBatch = ([System.IO.File]::ReadAllText($BatchFile) -replace "`r`n", "`n").TrimEnd("`n")
        if (-not [string]::IsNullOrWhiteSpace($RawBatch)) {
            $BatchRows = @($RawBatch -split "`n" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
            foreach ($BR in $BatchRows) {
                $BObj = $BR | ConvertFrom-Json
                $KdpRoyaltiesTotal += (Get-SafeNumber -InputObject $BObj -PropertyName "royalties_net")
            }
        }
    }

    $Multiplier = 0.0
    if ($BasisTotal -gt 0.0) {
        $Multiplier = [math]::Round((($NetTotal + $KdpRoyaltiesTotal) / $BasisTotal), 2)
    }

    $SnapPayload = [PSCustomObject]@{
        updated_utc            = (Get-Date).ToUniversalTime().ToString("o")
        entry_count            = @($Lines).Count
        total_gross_proceeds   = [math]::Round($GrossTotal, 2)
        total_fees_costs       = [math]::Round($FeesTotal, 2)
        total_net_cash         = [math]::Round($NetTotal, 2)
        total_cost_basis       = [math]::Round($BasisTotal, 2)
        total_realized_gain    = [math]::Round($GainTotal, 2)
        total_tax_reserve_est  = [math]::Round($TaxTotal, 2)
        total_reinvested       = [math]::Round($ReinvestTotal, 2)
        total_retained_cash    = [math]::Round($RetainedTotal, 2)
        linked_kdp_royalties   = [math]::Round($KdpRoyaltiesTotal, 2)
        liquidation_multiplier = $Multiplier
        external_witnesses     = @("ato.gov.au", "royal.uk")
    }

    Write-Utf8Lf -Path $SnapFile -Content ($SnapPayload | ConvertTo-Json -Depth 5)

    if ($LockReceipts -or (-not [string]::IsNullOrWhiteSpace($AssetId))) {
        if (Test-Path -LiteralPath $LedgerFile -PathType Leaf) {
            $LH = Get-Sha256Upper -FilePath $LedgerFile
            Write-Utf8Lf -Path "$LedgerFile.sha256" -Content "$LH  liquidation_ledger.jsonl"
        }
        $SH = Get-Sha256Upper -FilePath $SnapFile
        Write-Utf8Lf -Path "$SnapFile.sha256" -Content "$SH  liquidation_snapshot.json"
    }

    return $Multiplier
}

function Invoke-ReceiptAudit {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]$TargetDirs,
        [switch]$RewriteSidecars
    )
    $Rows = New-Object System.Collections.Generic.List[object]

    foreach ($ItemDir in @($TargetDirs)) {
        $Dir = [string]$ItemDir
        if ([string]::IsNullOrWhiteSpace($Dir)) { continue }
        if (-not (Test-Path -LiteralPath $Dir -PathType Container)) { continue }
        $RepoLabel = Split-Path -Leaf $Dir
        $Receipts = @(Get-ChildItem -LiteralPath $Dir -Filter "*.sha256" -File | Sort-Object Name)

        foreach ($Rec in $Receipts) {
            $RawText = (Get-Content -Raw -LiteralPath $Rec.FullName).Trim()
            $SplitParts = $RawText -split "\s+", 2
            $ExpectedHash = $SplitParts[0].ToUpperInvariant()
            $TargetRel = $Rec.BaseName
            if ($SplitParts.Count -gt 1 -and -not [string]::IsNullOrWhiteSpace($SplitParts[1])) {
                $TargetRel = $SplitParts[1].Trim()
            }
            $TargetFull = Join-Path $Dir $TargetRel

            if (-not (Test-Path -LiteralPath $TargetFull -PathType Leaf)) {
                $Rows.Add([PSCustomObject]@{
                    Repo    = $RepoLabel
                    Receipt = $Rec.Name
                    Target  = $TargetRel
                    Status  = "MISSING"
                })
                continue
            }

            $ActualHash = Get-Sha256Upper -FilePath $TargetFull
            if ($RewriteSidecars) {
                Write-Utf8Lf -Path $Rec.FullName -Content "$ActualHash  $TargetRel"
                $Rows.Add([PSCustomObject]@{
                    Repo    = $RepoLabel
                    Receipt = $Rec.Name
                    Target  = $TargetRel
                    Status  = "LOCKED"
                })
            }
            elseif ($ActualHash -eq $ExpectedHash) {
                $Rows.Add([PSCustomObject]@{
                    Repo    = $RepoLabel
                    Receipt = $Rec.Name
                    Target  = $TargetRel
                    Status  = "PASS"
                })
            }
            else {
                $Rows.Add([PSCustomObject]@{
                    Repo    = $RepoLabel
                    Receipt = $Rec.Name
                    Target  = $TargetRel
                    Status  = "FAIL"
                })
            }
        }
    }

    return @($Rows)
}

Invoke-AstGate -TargetDirs @($OracleDir, $PackageDir)

$CurrentMultiplier = Update-LiquidationState `
    -BaseDir $OracleDir `
    -AssetId $LogAssetId `
    -Description $LogDescription `
    -Gross $GrossProceeds `
    -Fees $FeesCosts `
    -Basis $CostBasis `
    -TaxRate $TaxReserveRate `
    -ReinvestRatio $ReinvestShare

if ($LockReceipts) {
    $ReceiptReport = Invoke-ReceiptAudit -TargetDirs @($OracleDir, $PackageDir) -RewriteSidecars
}
else {
    $ReceiptReport = Invoke-ReceiptAudit -TargetDirs @($OracleDir, $PackageDir)
}

$BadReceipts = @($ReceiptReport | Where-Object { $_.Status -eq "FAIL" -or $_.Status -eq "MISSING" })

Push-Location $OracleDir
try {
    $HeadCommit = (git rev-parse HEAD).Trim()
    $HeadTagList = @(git tag --points-at $HeadCommit)
    $HeadTagsStr = $HeadTagList -join ", "

    if ($RebuildBundle) {
        git bundle create $BundlePath --all
    }

    $BundleStatus = "MISSING"
    $BundleSha256 = "N/A"
    if (Test-Path -LiteralPath $BundlePath -PathType Leaf) {
        $PrevPref = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        try {
            [void](git bundle verify $BundlePath 2>&1)
            if ($LASTEXITCODE -eq 0) {
                $BundleStatus = "OK"
            }
            else {
                $BundleStatus = "FAIL"
            }
        }
        finally {
            $ErrorActionPreference = $PrevPref
        }
        $BundleSha256 = Get-Sha256Upper -FilePath $BundlePath
    }

    $PushResult = "SKIPPED"
    if ($CommitAndPush) {
        git add -A
        $Staged = @(git diff --cached --name-only)
        if ($Staged.Count -gt 0) {
            git commit -m $CommitMessage
            $HeadCommit = (git rev-parse HEAD).Trim()
            $HeadTagList = @(git tag --points-at $HeadCommit)
            $HeadTagsStr = $HeadTagList -join ", "
        }

        $PrevPref = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        try {
            git push $RemoteName $BranchName
            foreach ($TagItem in $HeadTagList) {
                if (-not [string]::IsNullOrWhiteSpace($TagItem)) {
                    git push $RemoteName $TagItem
                }
            }
            $PushResult = "PUSHED ($RemoteName/$BranchName)"
        }
        finally {
            $ErrorActionPreference = $PrevPref
        }
    }

    [PSCustomObject]@{
        HeadCommit       = $HeadCommit
        HeadTags         = $HeadTagsStr
        LiquidationMulti = $CurrentMultiplier
        ReceiptsTotal    = @($ReceiptReport).Count
        ReceiptsBad      = @($BadReceipts).Count
        BundlePath       = $BundlePath
        BundleStatus     = $BundleStatus
        BundleSha256     = $BundleSha256
        GitSync          = $PushResult
    } | Format-List

    if (@($BadReceipts).Count -gt 0) {
        Write-Warning "Receipts needing attention:"
        $BadReceipts | Format-Table -AutoSize
    }
}
finally {
    Pop-Location
}

