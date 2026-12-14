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
    [string]$TargetDir = "C:\Users\xyoai\BioMerkleOracle",
    [string]$ManifestPath = "C:\Users\xyoai\BioMerkleOracle\biomerkle-full-manifest.json",
    [string]$CommitMessage = "chore(oracle): sync BioMerkleOracle tree and full SHA-256 manifest",
    [string]$RemoteName = "origin",
    [string]$BranchName = "main",
    [switch]$ApplyPush
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $TargetDir -PathType Container)) {
    throw "Target directory not found: $TargetDir"
}

$ResolvedDir = (Resolve-Path -LiteralPath $TargetDir).Path
$ManifestName = [System.IO.Path]::GetFileName($ManifestPath)

$AllFiles = @(
    Get-ChildItem -LiteralPath $ResolvedDir -File -Recurse -ErrorAction SilentlyContinue |
        Where-Object {
            $_.FullName -notmatch '\\\.git\\' -and
            $_.Name -ne $ManifestName
        }
)

$HashedFiles = @(
    foreach ($File in $AllFiles) {
        $HashInfo = Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256
        [PSCustomObject]@{
            RelativePath = $HashInfo.Path.Substring($ResolvedDir.Length).TrimStart('\', '/')
            SHA256       = $HashInfo.Hash
            SizeBytes    = $File.Length
            LastWriteUtc = $File.LastWriteTimeUtc.ToString("o")
        }
    }
)

$ManifestDir = [System.IO.Path]::GetDirectoryName($ManifestPath)
if (-not [string]::IsNullOrWhiteSpace($ManifestDir) -and -not (Test-Path -LiteralPath $ManifestDir -PathType Container)) {
    New-Item -ItemType Directory -Path $ManifestDir -Force | Out-Null
}

[PSCustomObject]@{
    GeneratedUtc = (Get-Date).ToUniversalTime().ToString("o")
    TargetDir    = $ResolvedDir
    FileCount    = $HashedFiles.Count
    Files        = $HashedFiles
} | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $ManifestPath -Encoding utf8

Write-Host "Wrote recursive SHA-256 manifest ($($HashedFiles.Count) files) to: $ManifestPath" -ForegroundColor Green

Push-Location -LiteralPath $ResolvedDir
try {
    git add -A
    if ($LASTEXITCODE -ne 0) {
        throw "git add -A failed in $ResolvedDir."
    }

    $Pending = @(git diff --cached --name-only 2>&1)
    if ($Pending.Count -gt 0) {
        git commit -m $CommitMessage
        if ($LASTEXITCODE -ne 0) {
            throw "git commit failed in $ResolvedDir."
        }
        Write-Host "Committed $($Pending.Count) staged path(s)." -ForegroundColor Cyan
    }
    else {
        Write-Host "No new staged changes to commit." -ForegroundColor Yellow
    }

    if ($ApplyPush) {
        Write-Host "Pushing $BranchName to $RemoteName..." -ForegroundColor Green
        git push $RemoteName $BranchName
        if ($LASTEXITCODE -ne 0) {
            throw "git push failed to $RemoteName $BranchName."
        }
    }
    else {
        Write-Host "Commit complete. Re-run with -ApplyPush to push to $RemoteName $BranchName." -ForegroundColor Yellow
    }
}
finally {
    Pop-Location
}

