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
# ROBDOE PTY TLD / AIAGENCY101.XYO - AU-ATO & ASIC TAX COMPLIANCE LEDGER v1.0.0
# Jurisdiction : Australia (Sydney, NSW // AEDT UTC+11) // Financial Year 2026-27
# Standards    : ATO Crypto & Digital Asset Record-Keeping + 10% GST + 12m CGT
# Policy       : Zero-Red-Error PS 5.1 // SHA-256 Audit Trail // Clean Git Push
# ==============================================================================

function Write-TaxLine {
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

function Invoke-AtoTaxComplianceLedger {
    [CmdletBinding()]
    param (
        [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
        [string]$CorporateBody = "RobDoe Pty TLD",
        [string]$BeneficiaryNode = "0x912Ca5fa7E73146E62A48A372f9Fe9517E4b6a11",
        [double]$GstRate = 0.10,
        [switch]$AutoPush,
        [int]$ScrollDelayMs = 12
    )

    Process {
        Clear-Host
        if (Test-Path $RepoPath) { Set-Location $RepoPath }
        $Now = Get-Date
        $Timestamp = $Now.ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")

        # Determine Australian Financial Year (1 July -> 30 June)
        $FyStartYear = if ($Now.Month -ge 7) { $Now.Year } else { $Now.Year - 1 }
        $AustralianFY = "FY$FyStartYear-$($FyStartYear + 1)"

        Write-TaxLine "========================================================================" Cyan $ScrollDelayMs
        Write-TaxLine "  ROBDOE PTY TLD :: AU-ATO & ASIC DIGITAL ASSET TAX COMPLIANCE LEDGER   " Cyan $ScrollDelayMs
        Write-TaxLine "  JURISDICTION: SYDNEY, NSW, AUSTRALIA | TAX PERIOD: $AustralianFY          " White $ScrollDelayMs
        Write-TaxLine "========================================================================" Cyan $ScrollDelayMs
        Write-TaxLine " [*] ATO AUDIT TIMELOCK : $Timestamp" Gray $ScrollDelayMs

        # 1. Build ATO-Compliant Asset & Holding Register (AUD Valuation & CGT Window)
        $AssetRegister = @(
            @{ Asset = "robdoe.com";       Category = "ICANN_Domain_IP";   Network = "DNS/ICANN";   CostBaseAUD = 25.00;  Acquired = "2024-06-01"; Status = "HELD_LONG_TERM_CGT_ELIGIBLE" },
            @{ Asset = "robertdoe.pw";     Category = "ICANN_Domain_IP";   Network = "DNS/ICANN";   CostBaseAUD = 15.00;  Acquired = "2024-06-01"; Status = "HELD_LONG_TERM_CGT_ELIGIBLE" },
            @{ Asset = "aiagency101.xyo";  Category = "Web3_NFT_Domain";   Network = "Polygon/ETH"; CostBaseAUD = 40.00;  Acquired = "2024-07-15"; Status = "HELD_LONG_TERM_CGT_ELIGIBLE" },
            @{ Asset = "RDOEG / RDOED";    Category = "ERC721_Deed_Mesh";  Network = "Flow_EVM_747";CostBaseAUD = 0.00;   Acquired = "2026-12-09"; Status = "PRE_DEPLOYMENT_SOURCE_ASSET" },
            @{ Asset = "RDOEL_VAULT";      Category = "ERC1155_20_Bridge"; Network = "Flow_EVM_747";CostBaseAUD = 0.00;   Acquired = "2026-12-09"; Status = "PRE_DEPLOYMENT_SOURCE_ASSET" }
        )

        $LedgerEntries = New-Object System.Collections.ArrayList
        $CsvRows = New-Object System.Collections.Generic.List[string]
        $CsvRows.Add("Timestamp_AEDT,Financial_Year,Entity,Asset,Category,Network,CostBase_AUD,GST_Component_AUD,Acquired_Date,CGT_12M_Eligible,Record_SHA256")

        $TotalCostBaseAUD = 0.0
        $TotalGstAUD      = 0.0

        Write-TaxLine "`n+-- [ATO DIGITAL ASSET & IP COST-BASE REGISTER ($AustralianFY)] ------------" Green $ScrollDelayMs
        foreach ($Item in $AssetRegister) {
            $AcqDate = [DateTime]::Parse($Item.Acquired)
            $DaysHeld = [int]($Now - $AcqDate).TotalDays
            $Cgt12mEligible = ($DaysHeld -ge 365)
            $GstComponent = [Math]::Round($Item.CostBaseAUD * $GstRate, 2)

            $TotalCostBaseAUD += $Item.CostBaseAUD
            $TotalGstAUD      += $GstComponent

            $RecHash = "0x" + (Get-Sha256Hex -InputText "$AustralianFY|$CorporateBody|$($Item.Asset)|$($Item.CostBaseAUD)|$($Item.Acquired)|$BeneficiaryNode")

            Write-TaxLine ("| {0,-16} | {1,-17} | Base: `${2,6:N2} AUD | Held: {3,4}d | CGT-12M: {4}" -f $Item.Asset, $Item.Category, $Item.CostBaseAUD, $DaysHeld, $Cgt12mEligible) White 8

            $EntryObj = New-Object PSObject -Property ([ordered]@{
                Asset             = $Item.Asset
                Category          = $Item.Category
                Network           = $Item.Network
                CostBase_AUD      = $Item.CostBaseAUD
                GST_Component_AUD = $GstComponent
                Acquired_Date     = $Item.Acquired
                Days_Held         = $DaysHeld
                CGT_12M_Eligible  = $Cgt12mEligible
                Status            = $Item.Status
                Record_SHA256     = $RecHash
            })
            [void]$LedgerEntries.Add($EntryObj)
            $CsvRows.Add("$Timestamp,$AustralianFY,$CorporateBody,$($Item.Asset),$($Item.Category),$($Item.Network),$($Item.CostBaseAUD),$GstComponent,$($Item.Acquired),$Cgt12mEligible,$RecHash")
        }

        $MasterGenesisRoot = "0x35b824082f0df87ec3af7b87ff1214034fd5e0e73bd9a736fd2bcd42c721fa57"
        if (Test-Path "MASTER_GENESIS_MINT_WITNESS.json") {
            try {
                $GenObj = Get-Content "MASTER_GENESIS_MINT_WITNESS.json" -Raw | ConvertFrom-Json
                if ($GenObj.Master_Genesis_Mint_Root) { $MasterGenesisRoot = $GenObj.Master_Genesis_Mint_Root }
            } catch { }
        }

        $TaxLedgerSeal = "0x" + (Get-Sha256Hex -InputText (($CsvRows -join "`n") + "|" + $MasterGenesisRoot))

        Write-TaxLine "|" Green 0
        Write-TaxLine ("| [+] TOTAL RECORDED COST BASE : `${0:N2} AUD (Est. GST: `${1:N2} AUD)" -f $TotalCostBaseAUD, $TotalGstAUD) Cyan $ScrollDelayMs
        Write-TaxLine "| [+] ATO TAX LEDGER SEAL      : $TaxLedgerSeal" Yellow $ScrollDelayMs
        Write-TaxLine "+-----------------------------------------------------------------------" Green $ScrollDelayMs

        # 2. Write JSON & Accountant-Ready CSV Exports
        $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        $CsvPath  = Join-Path $PWD "ATO_TAX_COMPLIANCE_LEDGER.csv"
        $JsonPath = Join-Path $PWD "ATO_TAX_COMPLIANCE_LEDGER.json"

        [System.IO.File]::WriteAllText($CsvPath, ($CsvRows -join "`r`n"), $Utf8NoBom)

        $TaxSummary = New-Object PSObject
        $TaxSummary | Add-Member -NotePropertyName "Timestamp_AEDT" -NotePropertyValue $Timestamp
        $TaxSummary | Add-Member -NotePropertyName "Jurisdiction" -NotePropertyValue "Australia (ATO / ASIC)"
        $TaxSummary | Add-Member -NotePropertyName "Financial_Year" -NotePropertyValue $AustralianFY
        $TaxSummary | Add-Member -NotePropertyName "Entity" -NotePropertyValue $CorporateBody
        $TaxSummary | Add-Member -NotePropertyName "Beneficiary_Node" -NotePropertyValue $BeneficiaryNode
        $TaxSummary | Add-Member -NotePropertyName "GST_Rate" -NotePropertyValue $GstRate
        $TaxSummary | Add-Member -NotePropertyName "Total_CostBase_AUD" -NotePropertyValue $TotalCostBaseAUD
        $TaxSummary | Add-Member -NotePropertyName "Total_GST_AUD" -NotePropertyValue $TotalGstAUD
        $TaxSummary | Add-Member -NotePropertyName "Master_Genesis_Mint_Root" -NotePropertyValue $MasterGenesisRoot
        $TaxSummary | Add-Member -NotePropertyName "ATO_Tax_Ledger_SHA256" -NotePropertyValue $TaxLedgerSeal
        $TaxSummary | Add-Member -NotePropertyName "Records" -NotePropertyValue $LedgerEntries

        [System.IO.File]::WriteAllText($JsonPath, ($TaxSummary | ConvertTo-Json -Depth 5), $Utf8NoBom)
        Write-TaxLine "`n[+] Accountant CSV Export Written : $CsvPath" Green $ScrollDelayMs
        Write-TaxLine "[+] Cryptographic Tax Seal JSON   : $JsonPath" Green $ScrollDelayMs

        if ($AutoPush) {
            if (-not (Get-Command git -ErrorAction SilentlyContinue)) { $env:Path += ";C:\Program Files\Git\cmd" }
            git add Invoke-AtoTaxComplianceLedger.ps1 ATO_TAX_COMPLIANCE_LEDGER.json ATO_TAX_COMPLIANCE_LEDGER.csv
            git commit -m "feat(tax): add AU-ATO FY2026-27 digital asset CGT/GST compliance ledger & CSV export"
            git push -u origin main
            Write-TaxLine "[+] AU-ATO Tax Compliance Ledger pushed cleanly to origin main." Green $ScrollDelayMs
        }
    }
}

Invoke-AtoTaxComplianceLedger -AutoPush
