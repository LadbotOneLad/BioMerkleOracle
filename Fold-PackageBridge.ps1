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
    [switch]$SkipPush,
    [string]$OracleDir  = "C:\Users\xyoai\BioMerkleOracle",
    [string]$PackageDir = "C:\SPACE\deploy_package",
    [string]$BftState   = "D5C6D15B44627F49101FC538E454640654047C1BC76EB98AC25C0EAAE05A5280"
)

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$BridgeJsonName = "deploy_package_witness_bridge.json"
$BridgeShaName  = "deploy_package_witness_bridge.json.sha256"
$BridgeJsonPath = Join-Path $OracleDir $BridgeJsonName
$BridgeShaPath  = Join-Path $OracleDir $BridgeShaName
$SealPath       = Join-Path $OracleDir "roothash_seal.json"
$SealShaPath    = "$SealPath.sha256"
$ChainPath      = Join-Path $OracleDir "evm_audit_chain.jsonl"
$ChainShaPath   = "$ChainPath.sha256"

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$Sha256    = [System.Security.Cryptography.SHA256]::Create()

function Get-FileSha256Hex {
    param([Parameter(Mandatory = $true)][string]$FilePath)
    $Bytes = [System.IO.File]::ReadAllBytes($FilePath)
    $Hash  = $Sha256.ComputeHash($Bytes)
    return ([System.BitConverter]::ToString($Hash) -replace "-", "")
}

function Write-Utf8LfFile {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [Parameter(Mandatory = $true)][string]$Content
    )
    $Normalized = ($Content -replace "`r`n", "`n").TrimEnd("`n") + "`n"
    [System.IO.File]::WriteAllText($FilePath, $Normalized, $Utf8NoBom)
}

try {
    if (-not (Test-Path -LiteralPath $BridgeJsonPath -PathType Leaf) -or -not (Test-Path -LiteralPath $BridgeShaPath -PathType Leaf)) {
        throw "Missing $BridgeJsonName or $BridgeShaName in $OracleDir."
    }

    $PkgHead = "NONE"
    $BaseSha = "MISSING"
    if (Test-Path -LiteralPath $PackageDir -PathType Container) {
        Push-Location $PackageDir
        try {
            $PkgHead = (git rev-parse HEAD).Trim()
            $BaseReceipt = Join-Path $PackageDir "lt56-baseline.json.sha256"
            if (Test-Path -LiteralPath $BaseReceipt -PathType Leaf) {
                $BaseSha = (((Get-Content -Raw -LiteralPath $BaseReceipt).Trim() -split "\s+", 2)[0]).ToUpperInvariant()
            }
        }
        finally {
            Pop-Location
        }
    }

    Push-Location $OracleDir
    try {
        $WorkHead = (git rev-parse HEAD).Trim()
        $ExistingArtifacts = @()
        if (Test-Path -LiteralPath $SealPath -PathType Leaf) {
            $ExistingSeal = Get-Content -Raw -LiteralPath $SealPath | ConvertFrom-Json
            if ($null -ne $ExistingSeal.artifacts) {
                $ExistingArtifacts = @(
                    $ExistingSeal.artifacts | Where-Object {
                        $_.path -ne $BridgeJsonName -and $_.path -ne $BridgeShaName
                    }
                )
            }
        }

        $BridgeDigest = Get-FileSha256Hex -FilePath $BridgeJsonPath
        Write-Utf8LfFile -FilePath $BridgeShaPath -Content "$BridgeDigest  $BridgeJsonName"
        $BridgeShaDigest = Get-FileSha256Hex -FilePath $BridgeShaPath

        $MergedArtifacts = @($ExistingArtifacts) + @(
            [PSCustomObject]@{ path = $BridgeJsonName; sha256 = $BridgeDigest }
            [PSCustomObject]@{ path = $BridgeShaName;  sha256 = $BridgeShaDigest }
        )

        $RootLines = @("HEAD:$WorkHead", "BFT_STATE:$BftState", "PKG_HEAD:$PkgHead", "LT56_BASELINE_SHA256:$BaseSha")
        foreach ($Item in $MergedArtifacts) {
            $ItemPathStr    = [string]$Item.path
            $LocalCandidate = Join-Path $OracleDir $ItemPathStr
            $CurrentHash    = if (Test-Path -LiteralPath $LocalCandidate -PathType Leaf) {
                Get-FileSha256Hex -FilePath $LocalCandidate
            }
            else {
                ([string]$Item.sha256).ToUpperInvariant()
            }
            $Item.sha256 = $CurrentHash
            $RootLines  += "$ItemPathStr`:$CurrentHash"
        }

        $NewRootHash = ([System.BitConverter]::ToString(
            $Sha256.ComputeHash($Utf8NoBom.GetBytes((($RootLines -join "`n") + "`n")))
        ) -replace "-", "")

        $UpdatedSeal = [PSCustomObject]@{
            sealed_utc           = (Get-Date).ToUniversalTime().ToString("o")
            repo_dir             = $OracleDir
            head_commit          = $WorkHead
            bft_state_sha256     = $BftState
            deploy_package_dir   = $PackageDir
            deploy_package_head  = $PkgHead
            lt56_baseline_sha256 = $BaseSha
            external_witnesses   = @("ato.gov.au", "royal.uk")
            quantum_scale        = [PSCustomObject]@{ ratio = "1/7200"; day_seconds = 86400; slip_seconds = 12; arcmin_drift = 3 }
            artifact_count       = @($MergedArtifacts).Count
            roothash             = $NewRootHash
            artifacts            = @($MergedArtifacts)
        }

        Write-Utf8LfFile -FilePath $SealPath -Content ($UpdatedSeal | ConvertTo-Json -Depth 6)
        $NewSealDigest = Get-FileSha256Hex -FilePath $SealPath
        Write-Utf8LfFile -FilePath $SealShaPath -Content "$NewSealDigest  roothash_seal.json"

        $PrevChainHash = "GENESIS"
        $ExistingChain = @()
        if (Test-Path -LiteralPath $ChainPath -PathType Leaf) {
            $ExistingChain = @(
                (([System.IO.File]::ReadAllText($ChainPath) -replace "`r`n", "`n").TrimEnd("`n") -split "`n") |
                Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
            )
            if ($ExistingChain.Count -gt 0) {
                $PrevChainHash = ([System.BitConverter]::ToString(
                    $Sha256.ComputeHash($Utf8NoBom.GetBytes($ExistingChain[-1]))
                ) -replace "-", "")
            }
        }

        $NewChainRecord = [PSCustomObject]@{
            utc                = (Get-Date).ToUniversalTime().ToString("o")
            event              = "package_bridge_folded_into_roothash_seal"
            package_dir        = $PackageDir
            bridge_sha256      = $BridgeDigest
            roothash           = $NewRootHash
            seal_sha256        = $NewSealDigest
            external_witnesses = @("ato.gov.au", "royal.uk")
            prev_entry_sha     = $PrevChainHash
        } | ConvertTo-Json -Compress

        Write-Utf8LfFile -FilePath $ChainPath -Content ((@($ExistingChain) + @($NewChainRecord)) -join "`n")
        $ChainDigest = Get-FileSha256Hex -FilePath $ChainPath
        Write-Utf8LfFile -FilePath $ChainShaPath -Content "$ChainDigest  evm_audit_chain.jsonl"

        git add -- $BridgeJsonName $BridgeShaName roothash_seal.json roothash_seal.json.sha256 evm_audit_chain.jsonl evm_audit_chain.jsonl.sha256
        if (@(git diff --cached --name-only).Count -gt 0) {
            git commit -m "chore(seal): fold package witness bridge into roothash $NewRootHash"
            if ($LASTEXITCODE -ne 0) { throw "Git commit failed." }
        }

        $SealedCommit = (git rev-parse HEAD).Trim()
        $RootTagName  = "roothash-" + $NewRootHash.Substring(0, 12).ToLowerInvariant()
        if (@(git tag -l $RootTagName).Count -eq 0) {
            git tag -a $RootTagName $SealedCommit -m "Sealed roothash $NewRootHash at commit $SealedCommit"
            if ($LASTEXITCODE -ne 0) { throw "Git tag creation failed." }
        }

        $PushResult = "SKIPPED"
        if (-not $SkipPush) {
            $PrevErr = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            try {
                git push origin main
                $mainExit = $LASTEXITCODE
                git push origin $RootTagName
                $tagExit = $LASTEXITCODE

                if ($mainExit -eq 0 -and $tagExit -eq 0) {
                    $PushResult = "PUSHED"
                }
                else {
                    $PushResult = "FAILED (main=$mainExit, tag=$tagExit)"
                }
            }
            finally {
                $ErrorActionPreference = $PrevErr
            }
        }

        [PSCustomObject]@{
            Commit       = $SealedCommit
            RootTag      = $RootTagName
            RootHash     = $NewRootHash
            SealSha256   = $NewSealDigest
            BridgeSha256 = $BridgeDigest
            OriginPush   = $PushResult
        } | Format-List
    }
    finally {
        Pop-Location
    }
}
finally {
    $Sha256.Dispose()
}

