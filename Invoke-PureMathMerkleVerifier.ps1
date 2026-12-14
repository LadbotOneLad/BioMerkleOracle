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
    [string]$TargetDir = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($TargetDir) -or -not (Test-Path -LiteralPath $TargetDir)) {
    $TargetDir = (Get-Location).Path
}

function Get-Sha256Hex {
    param([string]$InputText)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($InputText)
        return ([System.BitConverter]::ToString($sha.ComputeHash($bytes))).Replace("-", "").ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
}

# 1. Pure Math: Generalized 3n + 7 Trajectory & Stopping Time
function Measure-Collatz3nPlus7 {
    param([int64]$StartN)
    [int64]$n = $StartN
    [int64]$maxVal = $n
    $steps = 0
    $seen = New-Object 'System.Collections.Generic.HashSet[int64]'

    while ($steps -lt 500 -and -not $seen.Contains($n)) {
        [void]$seen.Add($n)
        if ($n -gt $maxVal) { $maxVal = $n }
        if ($n -eq 1) { break }
        if (($n % 2) -eq 0) {
            $n = [int64]($n / 2)
        } else {
            if ($n -gt 3000000000000000000) { break }
            $n = (3 * $n) + 7
        }
        $steps++
    }

    return [ordered]@{
        start_n     = $StartN
        steps       = $steps
        peak_value  = $maxVal
        final_state = if ($n -eq 1) { "Converged to 1" } elseif ($seen.Contains($n)) { "Cycle detected at $n" } else { "Max steps reached" }
    }
}

# 2. Pure Math: Mandelbrot Escape-Time Orbit (z_k+1 = z_k^2 + c)
function Measure-MandelbrotOrbit {
    param([double]$Cr, [double]$Ci, [int]$MaxIter = 100)
    $zr = 0.0; $zi = 0.0; $iter = 0
    while (($zr * $zr + $zi * $zi -le 4.0) -and ($iter -lt $MaxIter)) {
        $tmp = $zr * $zr - $zi * $zi + $Cr
        $zi = 2.0 * $zr * $zi + $Ci
        $zr = $tmp
        $iter++
    }
    return [ordered]@{
        c_real      = $Cr
        c_imag      = $Ci
        iterations  = $iter
        bounded     = ($iter -eq $MaxIter)
        final_norm  = [Math]::Round([Math]::Sqrt($zr * $zr + $zi * $zi), 6)
    }
}

# 3. Cryptographic Merkle Root Over Local Files (Read-Only Integrity Check)
$files = @(Get-ChildItem -LiteralPath $TargetDir -File | Sort-Object Name)
$leafHashes = New-Object 'System.Collections.Generic.List[string]'
$manifest = New-Object 'System.Collections.Generic.List[object]'

foreach ($f in $files) {
    $h = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    $leafHashes.Add($h)
    $manifest.Add([ordered]@{
        file   = $f.Name
        bytes  = $f.Length
        sha256 = $h
    })
}

$level = $leafHashes.ToArray()
if ($level.Count -eq 0) { $level = @(Get-Sha256Hex -InputText "EMPTY_DIR") }
while ($level.Count -gt 1) {
    $next = New-Object 'System.Collections.Generic.List[string]'
    for ($i = 0; $i -lt $level.Count; $i += 2) {
        $left = $level[$i]
        $right = if (($i + 1) -lt $level.Count) { $level[$i + 1] } else { $left }
        $next.Add((Get-Sha256Hex -InputText "$left$right"))
    }
    $level = $next.ToArray()
}

$merkleRoot = $level[0]
$collatzResult = Measure-Collatz3nPlus7 -StartN 27
$mandelbrotResult = Measure-MandelbrotOrbit -Cr -0.743643887037151 -Ci 0.131825904205330 -MaxIter 250

$output = [ordered]@{
    generated_at_utc    = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    directory_verified  = $TargetDir
    files_hashed        = $files.Count
    merkle_root_sha256  = $merkleRoot
    math_collatz_3n7    = $collatzResult
    math_mandelbrot     = $mandelbrotResult
    file_manifest       = $manifest
}

$outPath = Join-Path $TargetDir "MATH_MERKLE_VERIFICATION_$($merkleRoot.Substring(0,12)).json"
$output | ConvertTo-Json -Depth 5 | Set-Content -Path $outPath -Encoding UTF8

Write-Host "`n==========================================================================" -ForegroundColor Cyan
Write-Host "  PURE MATH & FILE INTEGRITY MERKLE VERIFICATION COMPLETE" -ForegroundColor Green
Write-Host "  Files Verified    : $($files.Count)" -ForegroundColor White
Write-Host "  Merkle RootHash   : $merkleRoot" -ForegroundColor Yellow
Write-Host "  3n+7 (Seed 27)    : Peak $($collatzResult.peak_value) in $($collatzResult.steps) steps ($($collatzResult.final_state))" -ForegroundColor Magenta
Write-Host "  Mandelbrot Orbit  : $($mandelbrotResult.iterations) iters | Bounded: $($mandelbrotResult.bounded)" -ForegroundColor Cyan
Write-Host "  Saved Proof JSON  : $outPath" -ForegroundColor Gray
Write-Host "==========================================================================" -ForegroundColor Cyan

