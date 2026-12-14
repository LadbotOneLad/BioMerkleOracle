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
    [string]$AtoUrl = "https://www.ato.gov.au/tax-rates-and-codes/tax-rates-foreign-residents",
    [string]$RoyalUrl = "https://www.royal.uk/"
)

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$Utf8 = New-Object System.Text.UTF8Encoding($false)
$Sha256 = [System.Security.Cryptography.SHA256]::Create()

function Get-HexSha256FromBytes {
    param([byte[]]$Bytes)
    return ([System.BitConverter]::ToString($Sha256.ComputeHash($Bytes)) -replace "-", "")
}

function Get-HexSha256FromFile {
    param([string]$Path)
    return (Get-HexSha256FromBytes -Bytes ([System.IO.File]::ReadAllBytes($Path)))
}

function Write-Lf {
    param([string]$Path, [string]$Content)
    $Norm = ($Content -replace "`r`n", "`n").TrimEnd("`n") + "`n"
    [System.IO.File]::WriteAllText($Path, $Norm, $Utf8)
}

function Invoke-WitnessProbe {
    param([string]$Name, [string]$Url)
    try {
        $Resp = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 20
        $RawBytes = if ($null -ne $Resp.RawContentStream) {
            $Ms = New-Object System.IO.MemoryStream
            $Resp.RawContentStream.Position = 0
            $Resp.RawContentStream.CopyTo($Ms)
            $Ms.ToArray()
        }
        else {
            $Utf8.GetBytes([string]$Resp.Content)
        }
        $BodyHash = Get-HexSha256FromBytes -Bytes $RawBytes
        return [PSCustomObject]@{
            witness      = $Name
            url          = $Url
            status       = "ONLINE"
            http_code    = [int]$Resp.StatusCode
            byte_length  = $RawBytes.Count
            body_sha256  = $BodyHash
            checked_utc  = (Get-Date).ToUniversalTime().ToString("o")
        }
    }
    catch {
        $ErrMsg = $_.Exception.Message
        $ErrHash = Get-HexSha256FromBytes -Bytes ($Utf8.GetBytes("$Name|$Url|$ErrMsg"))
        return [PSCustomObject]@{
            witness      = $Name
            url          = $Url
            status       = "OFFLINE_OR_BLOCKED"
            http_code    = 0
            byte_length  = 0
            body_sha256  = $ErrHash
            error        = $ErrMsg
            checked_utc  = (Get-Date).ToUniversalTime().ToString("o")
        }
    }
}

try {
    $AtoWitness = Invoke-WitnessProbe -Name "ATO" -Url $AtoUrl
    $RoyalWitness = Invoke-WitnessProbe -Name "ROYAL_UK" -Url $RoyalUrl

    $WitnessBundle = [PSCustomObject]@{
        generated_utc = (Get-Date).ToUniversalTime().ToString("o")
        erc1155_batch = "external_witness_set"
        tangle_role   = "external_anchor_nodes"
        witnesses     = @($AtoWitness, $RoyalWitness)
    }

    $WitnessJson = Join-Path $OracleDir "ato_royal_witness.json"
    $WitnessSha = "$WitnessJson.sha256"
    Write-Lf -Path $WitnessJson -Content ($WitnessBundle | ConvertTo-Json -Depth 5)
    $WHash = Get-HexSha256FromFile -Path $WitnessJson
    Write-Lf -Path $WitnessSha -Content "$WHash  ato_royal_witness.json"

    $ParentFiles = @(
        "roothash_seal.json",
        "kdp_ato_hmrc_ledger.jsonl",
        "sovereign_wealth_snapshot.json",
        "eco_token_tangle_manifest.json",
        "ato_royal_witness.json"
    )
    $Parents = @()
    foreach ($PF in $ParentFiles) {
        $Full = Join-Path $OracleDir $PF
        if (Test-Path -LiteralPath $Full -PathType Leaf) {
            $Parents += [PSCustomObject]@{
                artifact = $PF
                sha256   = (Get-HexSha256FromFile -Path $Full)
            }
        }
    }

    $TangleFile = Join-Path $OracleDir "tangle_witness_graph.json"
    $TangleSha = "$TangleFile.sha256"
    $GraphObj = [PSCustomObject]@{
        generated_utc = (Get-Date).ToUniversalTime().ToString("o")
        standards     = @("ERC-20", "ERC-721", "ERC-1155")
        topology      = "TANGLE_DAG"
        parents       = $Parents
    }
    Write-Lf -Path $TangleFile -Content ($GraphObj | ConvertTo-Json -Depth 5)
    $THash = Get-HexSha256FromFile -Path $TangleFile
    Write-Lf -Path $TangleSha -Content "$THash  tangle_witness_graph.json"

    $ChainPath = Join-Path $OracleDir "evm_audit_chain.jsonl"
    $PrevHash = "GENESIS"
    $Existing = @()
    if (Test-Path -LiteralPath $ChainPath -PathType Leaf) {
        $Existing = @((([System.IO.File]::ReadAllText($ChainPath) -replace "`r`n", "`n").TrimEnd("`n") -split "`n") | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        if ($Existing.Count -gt 0) {
            $PrevHash = Get-HexSha256FromBytes -Bytes ($Utf8.GetBytes($Existing[-1]))
        }
    }

    $Entry = [PSCustomObject]@{
        utc             = (Get-Date).ToUniversalTime().ToString("o")
        event           = "ato_royal_uk_tangle_witness_seal"
        witness_sha256  = $WHash
        tangle_sha256   = $THash
        ato_status      = $AtoWitness.status
        royal_uk_status = $RoyalWitness.status
        prev_entry_sha  = $PrevHash
    } | ConvertTo-Json -Compress

    Write-Lf -Path $ChainPath -Content ((@($Existing) + @($Entry)) -join "`n")

    @($AtoWitness, $RoyalWitness) | Format-Table -AutoSize
    [PSCustomObject]@{
        WitnessJson   = $WitnessJson
        WitnessSha256 = $WHash
        TangleJson    = $TangleFile
        TangleSha256  = $THash
        ParentCount   = $Parents.Count
    } | Format-List
}
finally {
    $Sha256.Dispose()
}

