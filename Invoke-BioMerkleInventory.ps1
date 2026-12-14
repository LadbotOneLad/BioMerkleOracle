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
    [string]$BaselineOut = "",
    [switch]$IncludeSubdirs
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $TargetDir -PathType Container)) {
    throw "Directory not found: $TargetDir"
}

$ResolvedDir = (Resolve-Path -LiteralPath $TargetDir).Path

if ($IncludeSubdirs) {
    $Files = @(
        Get-ChildItem -LiteralPath $ResolvedDir -File -Recurse -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -notmatch '\\\.git\\' }
    )
}
else {
    $Files = @(Get-ChildItem -LiteralPath $ResolvedDir -File -ErrorAction SilentlyContinue)
}

$Dirs = @(Get-ChildItem -LiteralPath $ResolvedDir -Directory -ErrorAction SilentlyContinue)

Write-Host "=== BIOMERKLE ORACLE INVENTORY ===" -ForegroundColor Cyan
Write-Host "Target      : $ResolvedDir"
Write-Host "Directories : $($Dirs.Count)"
Write-Host "Files       : $($Files.Count)"

$ByExt = @(
    $Files |
        Group-Object -Property {
            if ([string]::IsNullOrEmpty($_.Extension)) { "[no-ext]" } else { $_.Extension.ToLowerInvariant() }
        } |
        Sort-Object -Property Count -Descending
)

Write-Host "--- By Extension ---" -ForegroundColor Yellow
foreach ($Group in $ByExt) {
    $TotalBytes = ($Group.Group | Measure-Object -Property Length -Sum).Sum
    Write-Host ("  {0,-12} : {1,3} files ({2,10:N0} bytes)" -f $Group.Name, $Group.Count, $TotalBytes)
}

$GitDir = Join-Path -Path $ResolvedDir -ChildPath ".git"
if (Test-Path -LiteralPath $GitDir) {
    Push-Location -LiteralPath $ResolvedDir
    try {
        Write-Host "--- Git Status & Remotes ---" -ForegroundColor Yellow
        git remote -v
        git status --short
    }
    finally {
        Pop-Location
    }
}

if (-not [string]::IsNullOrWhiteSpace($BaselineOut)) {
    $HashedEntries = @(
        foreach ($File in $Files) {
            $HashObj = Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256
            [PSCustomObject]@{
                RelativePath = $HashObj.Path.Substring($ResolvedDir.Length).TrimStart('\', '/')
                SHA256       = $HashObj.Hash
                SizeBytes    = $File.Length
                LastWriteUtc = $File.LastWriteTimeUtc.ToString("o")
            }
        }
    )

    $Manifest = [PSCustomObject]@{
        GeneratedUtc = (Get-Date).ToUniversalTime().ToString("o")
        TargetDir    = $ResolvedDir
        FileCount    = $HashedEntries.Count
        Files        = $HashedEntries
    }

    $Manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $BaselineOut -Encoding utf8
    Write-Host "Saved hash manifest to: $BaselineOut" -ForegroundColor Green
}

