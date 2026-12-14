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
    [string]$OracleDir = "C:\Users\xyoai\BioMerkleOracle",
    [string]$PkgDir = "C:\SPACE\deploy_package",
    [string]$BftState = "D5C6D15B44627F49101FC538E454640654047C1BC76EB98AC25C0EAAE05A5280"
)

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$BundlePath = Join-Path $env:TEMP "BioMerkleOracle_HEAD.bundle"
$BundleShaPath = "$BundlePath.sha256"
$Utf8 = New-Object System.Text.UTF8Encoding($false)
$Sha256 = [System.Security.Cryptography.SHA256]::Create()

try {
    $PkgHead = "NONE"
    if (Test-Path -LiteralPath $PkgDir -PathType Container) {
        Push-Location $PkgDir
        try {
            $PkgHead = (git rev-parse HEAD).Trim()
        }
        finally {
            Pop-Location
        }
    }

    $BaseShaFile = Join-Path $PkgDir "lt56-baseline.json.sha256"
    $BaseHash = if (Test-Path -LiteralPath $BaseShaFile -PathType Leaf) {
        (((Get-Content -Raw -LiteralPath $BaseShaFile).Trim() -split "\s+", 2)[0]).ToUpperInvariant()
    }
    else {
        "MISSING"
    }

    Push-Location $OracleDir
    try {
        git add -- evm_audit_chain.jsonl
        if (@(git diff --cached --name-only).Count -gt 0) {
            git commit -m "chore(audit): record audit chain state before seal" -- evm_audit_chain.jsonl
        }
        $OracleHead = (git rev-parse HEAD).Trim()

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
            "slip_payload.json.sha256"
        )
        $Rows = @()
        $Lines = @("HEAD:$OracleHead", "BFT_STATE:$BftState", "PKG_HEAD:$PkgHead", "LT56_BASELINE_SHA256:$BaseHash")

        foreach ($F in $Files) {
            $P = Join-Path $OracleDir $F
            if (Test-Path -LiteralPath $P -PathType Leaf) {
                $H = ([System.BitConverter]::ToString($Sha256.ComputeHash([System.IO.File]::ReadAllBytes($P))) -replace "-", "")
                $Rows += [PSCustomObject]@{ path = $F; sha256 = $H }
                $Lines += "${F}:$H"
            }
        }

        $Root = ([System.BitConverter]::ToString($Sha256.ComputeHash($Utf8.GetBytes((($Lines -join "`n") + "`n")))) -replace "-", "")
        $Seal = [PSCustomObject]@{
            sealed_utc           = (Get-Date).ToUniversalTime().ToString("o")
            repo_dir             = $OracleDir
            head_commit          = $OracleHead
            bft_state_sha256     = $BftState
            deploy_package_dir   = $PkgDir
            deploy_package_head  = $PkgHead
            lt56_baseline_sha256 = $BaseHash
            artifact_count       = $Rows.Count
            roothash             = $Root
            artifacts            = $Rows
        } | ConvertTo-Json -Depth 6

        $OutJson = Join-Path $OracleDir "roothash_seal.json"
        $OutSha = "$OutJson.sha256"
        [System.IO.File]::WriteAllText($OutJson, (($Seal -replace "`r`n", "`n").TrimEnd("`n") + "`n"), $Utf8)
        $SealHash = ([System.BitConverter]::ToString($Sha256.ComputeHash([System.IO.File]::ReadAllBytes($OutJson))) -replace "-", "")
        [System.IO.File]::WriteAllText($OutSha, "$SealHash  roothash_seal.json`n", $Utf8)

        git add -- roothash_seal.json roothash_seal.json.sha256
        if (@(git diff --cached --name-only).Count -gt 0) {
            git commit -m "chore(seal): bind roothash $Root via Sync-OracleSuite" -- roothash_seal.json roothash_seal.json.sha256
            $OracleHead = (git rev-parse HEAD).Trim()
        }

        $RootTag = "roothash-" + $Root.Substring(0, 12).ToLowerInvariant()
        if (@(git tag -l $RootTag).Count -eq 0) {
            git tag -a $RootTag $OracleHead -m "Sealed roothash $Root at commit $OracleHead"
        }

        if ($Push) {
            $Prev = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            try {
                git push origin main
                git push origin --tags
            }
            finally {
                $ErrorActionPreference = $Prev
            }
        }

        git bundle create $BundlePath --all
        git bundle verify $BundlePath
        $BundleHash = ([System.BitConverter]::ToString($Sha256.ComputeHash([System.IO.File]::ReadAllBytes($BundlePath))) -replace "-", "")
        [System.IO.File]::WriteAllText($BundleShaPath, "$BundleHash  BioMerkleOracle_HEAD.bundle`n", $Utf8)

        $Receipts = @()
        foreach ($Dir in @($OracleDir, $PkgDir)) {
            if (Test-Path -LiteralPath $Dir -PathType Container) {
                Get-ChildItem -LiteralPath $Dir -Filter "*.sha256" -File | ForEach-Object {
                    $Parts = ((Get-Content -Raw -LiteralPath $_.FullName).Trim() -split "\s+", 2)
                    $Exp = $Parts[0].ToUpperInvariant()
                    $Rel = if ($Parts.Count -gt 1 -and -not [string]::IsNullOrWhiteSpace($Parts[1])) { $Parts[1].Trim() } else { $_.BaseName }
                    $Target = Join-Path $Dir $Rel
                    $Act = if (Test-Path -LiteralPath $Target -PathType Leaf) {
                        ([System.BitConverter]::ToString($Sha256.ComputeHash([System.IO.File]::ReadAllBytes($Target))) -replace "-", "")
                    }
                    else {
                        $null
                    }
                    $Status = if ($null -eq $Act) { "MISSING" } elseif ($Act -eq $Exp) { "PASS" } else { "FAIL" }
                    $Receipts += [PSCustomObject]@{
                        Repo    = Split-Path -Leaf $Dir
                        Receipt = $_.Name
                        Target  = $Rel
                        Status  = $Status
                        Digest  = $Exp
                    }
                }
            }
        }

        $Receipts | Format-Table -AutoSize
        [PSCustomObject]@{
            FinalCommit  = $OracleHead
            RootTag      = $RootTag
            RootHash     = $Root
            SealSha256   = $SealHash
            BundlePath   = $BundlePath
            BundleSha256 = $BundleHash
            Pushed       = [bool]$Push
        } | Format-List
    }
    finally {
        Pop-Location
    }
}
finally {
    $Sha256.Dispose()
}

