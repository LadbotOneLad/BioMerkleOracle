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
param (
    [string]$RepoDir = "C:\Users\xyoai\BioMerkleOracle",
    [string]$RemoteName = "origin",
    [string]$TargetCommit = "61894fdfb154b0ba9fa4d8753085ba91d891175c",
    [string]$TagName = "v1.0.0-biomerkle",
    [string]$ManifestPath = "C:\Users\xyoai\BioMerkleOracle\biomerkle-full-manifest.json",
    [string]$DependabotBranch = "dependabot/pip/licenses_baked/pip-ab24f400fd"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $RepoDir -PathType Container)) {
    throw "Repository directory not found: $RepoDir"
}
if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) {
    throw "Manifest file not found: $ManifestPath"
}

$ResolvedRepo = (Resolve-Path -LiteralPath $RepoDir).Path

Push-Location -LiteralPath $ResolvedRepo
try {
    Write-Host "=== 1. ANNOTATED TAG & PUSH ===" -ForegroundColor Cyan
    git rev-parse --verify "${TargetCommit}^{commit}" 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "Commit not found in local object store: $TargetCommit"
    }

    $ExistingTag = @(git tag -l $TagName 2>&1)
    if ($ExistingTag.Count -eq 0) {
        git tag -a $TagName $TargetCommit -m "BioMerkleOracle verified manifest release at $TargetCommit"
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to create tag $TagName on $TargetCommit."
        }
        Write-Host "Created annotated tag '$TagName' on $TargetCommit" -ForegroundColor Green
    }
    else {
        Write-Host "Tag '$TagName' already exists. Skipping creation." -ForegroundColor Yellow
    }

    git push $RemoteName $TagName
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to push tag $TagName to $RemoteName."
    }
    Write-Host "Pushed tag '$TagName' to $RemoteName." -ForegroundColor Green

    Write-Host "=== 2. SHA-256 MANIFEST VERIFICATION ===" -ForegroundColor Cyan
    $Manifest = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json
    $ExpectedEntries = @($Manifest.Files)
    $Mismatches = New-Object System.Collections.Generic.List[string]
    $Missing = New-Object System.Collections.Generic.List[string]

    foreach ($Entry in $ExpectedEntries) {
        $FullFilePath = Join-Path -Path $ResolvedRepo -ChildPath $Entry.RelativePath
        if (-not (Test-Path -LiteralPath $FullFilePath -PathType Leaf)) {
            $Missing.Add($Entry.RelativePath) | Out-Null
            continue
        }

        $ActualHash = (Get-FileHash -LiteralPath $FullFilePath -Algorithm SHA256).Hash
        if ($ActualHash -ne $Entry.SHA256) {
            $Mismatches.Add("$($Entry.RelativePath) (expected $($Entry.SHA256), got $ActualHash)") | Out-Null
        }
    }

    Write-Host "Manifest Entries : $($ExpectedEntries.Count)"
    Write-Host "Missing Files    : $($Missing.Count)"
    Write-Host "Hash Mismatches  : $($Mismatches.Count)"

    foreach ($Item in $Missing) {
        Write-Host "  MISSING  : $Item" -ForegroundColor Red
    }
    foreach ($Item in $Mismatches) {
        Write-Host "  MISMATCH : $Item" -ForegroundColor Red
    }

    if ($Missing.Count -eq 0 -and $Mismatches.Count -eq 0) {
        Write-Host "All $($ExpectedEntries.Count) manifest file hashes verified clean." -ForegroundColor Green
    }

    Write-Host "=== 3. INSPECT DEPENDABOT BRANCH ===" -ForegroundColor Cyan
    git fetch $RemoteName --prune
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to fetch from $RemoteName."
    }

    $RemoteBranchRef = "$RemoteName/$DependabotBranch"
    git rev-parse --verify "${RemoteBranchRef}^{commit}" 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Branch Ref : $RemoteBranchRef" -ForegroundColor Yellow
        git log -n 5 --oneline $RemoteBranchRef
        Write-Host "--- Diff vs HEAD ---" -ForegroundColor Yellow
        git diff --stat "HEAD..$RemoteBranchRef"
        git diff "HEAD..$RemoteBranchRef"
    }
    else {
        Write-Host "Remote branch not found: $RemoteBranchRef" -ForegroundColor Yellow
    }
}
finally {
    Pop-Location
}

