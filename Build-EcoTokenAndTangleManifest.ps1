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
    [string]$PkgDir = "C:\SPACE\deploy_package",
    [string]$Erc20Symbol = "SOVKDP",
    [string]$Erc721Symbol = "ROOTSEAL",
    [string]$Erc1155Symbol = "WITBATCH"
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
    $TrackedCandidates = @(
        "roothash_seal.json",
        "trinity_witness_mint.json",
        "slip_payload.json",
        "kdp_ato_hmrc_ledger.jsonl",
        "sovereign_wealth_snapshot.json",
        "evm_audit_chain.jsonl"
    )

    $Parents = @()
    foreach ($Name in $TrackedCandidates) {
        $Full = Join-Path $OracleDir $Name
        if (Test-Path -LiteralPath $Full -PathType Leaf) {
            $Parents += [PSCustomObject]@{
                artifact = $Name
                sha256   = (Get-HexSha256 -Path $Full)
            }
        }
    }

    $PkgBaselineSha = "MISSING"
    $PkgBaseFile = Join-Path $PkgDir "lt56-baseline.json"
    if (Test-Path -LiteralPath $PkgBaseFile -PathType Leaf) {
        $PkgBaselineSha = Get-HexSha256 -Path $PkgBaseFile
    }

    $Manifest = [PSCustomObject]@{
        generated_utc = (Get-Date).ToUniversalTime().ToString("o")
        standards     = [PSCustomObject]@{
            erc20   = [PSCustomObject]@{ symbol = $Erc20Symbol; mode = "fungible_royalty_and_reserve_accounting" }
            erc721  = [PSCustomObject]@{ symbol = $Erc721Symbol; mode = "unique_roothash_and_trinity_seals" }
            erc1155 = [PSCustomObject]@{ symbol = $Erc1155Symbol; mode = "multi_artifact_batch_witness_set" }
        }
        tangle_dag    = [PSCustomObject]@{
            topology          = "directed_acyclic_witness_links"
            pkg_baseline_sha  = $PkgBaselineSha
            parent_digests    = $Parents
        }
    }

    $OutJson = Join-Path $OracleDir "eco_token_tangle_manifest.json"
    $OutSha = "$OutJson.sha256"
    Write-Lf -Path $OutJson -Content ($Manifest | ConvertTo-Json -Depth 6)
    $ManifestSha = Get-HexSha256 -Path $OutJson
    Write-Lf -Path $OutSha -Content "$ManifestSha  eco_token_tangle_manifest.json"

    $ChainPath = Join-Path $OracleDir "evm_audit_chain.jsonl"
    $PrevHash = "GENESIS"
    $Existing = @()
    if (Test-Path -LiteralPath $ChainPath -PathType Leaf) {
        $Existing = @((([System.IO.File]::ReadAllText($ChainPath) -replace "`r`n", "`n").TrimEnd("`n") -split "`n") | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        if ($Existing.Count -gt 0) {
            $PrevHash = ([System.BitConverter]::ToString($Sha256.ComputeHash($Utf8.GetBytes($Existing[-1]))) -replace "-", "")
        }
    }

    $Entry = [PSCustomObject]@{
        utc            = (Get-Date).ToUniversalTime().ToString("o")
        event          = "eco_erc20_721_1155_tangle_manifest"
        manifest_sha256 = $ManifestSha
        parent_count   = $Parents.Count
        prev_entry_sha = $PrevHash
    } | ConvertTo-Json -Compress

    Write-Lf -Path $ChainPath -Content ((@($Existing) + @($Entry)) -join "`n")

    $Actual = Get-HexSha256 -Path $OutJson
    [PSCustomObject]@{
        ManifestPath   = $OutJson
        ManifestSha256 = $ManifestSha
        ReceiptMatch   = ($Actual -eq $ManifestSha)
        ParentLinks    = $Parents.Count
    } | Format-List
}
finally {
    $Sha256.Dispose()
}

