#requires -Version 5.1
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
param(
    [string]$BioDir    = "C:\Users\xyoai\BioMerkleOracle",
    [string]$CoreDir   = "C:\RobDoe-Merkle-Core",
    [string]$TronDir   = "C:\Tron-grid",
    [string]$SshDir    = "$env:USERPROFILE\.ssh",
    [switch]$RegisterScheduledTask,
    [switch]$CreateColdBundles
)

$ErrorActionPreference = "Stop"

Write-Host "`n==============================================================================" -ForegroundColor Cyan
Write-Host " ROBDOE PTY TLD :: FINAL VERIFIER, SCHEDULER & COLD-BUNDLE ENGINE (PS 5.1)" -ForegroundColor White
Write-Host "==============================================================================`n" -ForegroundColor Cyan

# 1. Byte-Exact 3/3 Ed25519 Signature Verification on DOOZY_WITNESS_MASTER_SEAL.json
Write-Host "=== 1. VERIFYING 3/3 WITNESS QUORUM SIGNATURES ===" -ForegroundColor Cyan
$SealFile    = Join-Path $BioDir "DOOZY_WITNESS_MASTER_SEAL.json"
$AllowedFile = Join-Path $SshDir "allowed_signers"

if ((Test-Path -LiteralPath $SealFile) -and (Test-Path -LiteralPath $AllowedFile)) {
    $Principals = Get-Content -LiteralPath $AllowedFile | Where-Object { $_ -match '\S' -and $_ -notmatch '^\s*#' } | ForEach-Object { ($_ -split '\s+')[0] }
    $SigFiles   = Get-ChildItem -LiteralPath $BioDir -Filter "DOOZY_WITNESS_MASTER_SEAL.json.*.sig"
    $Verified   = 0

    foreach ($sig in $SigFiles) {
        $Matched = $false
        foreach ($id in $Principals) {
            $PrevEAP = $ErrorActionPreference; $ErrorActionPreference = "Continue"
            $out = cmd /c "type `"$SealFile`" | ssh-keygen -Y verify -f `"$AllowedFile`" -I `"$id`" -n file -s `"$($sig.FullName)`" 2>&1"
            $ErrorActionPreference = $PrevEAP
            if ($LASTEXITCODE -eq 0 -or $out -match "Good `"file`" signature") {
                $Verified++
                $Matched = $true
                Write-Host ("[PASS] {0} -> Principal: {1}" -f $sig.Name, $id) -ForegroundColor Green
                break
            }
        }
        if (-not $Matched) {
            Write-Host ("[FAIL] {0} -> Could not match principal in allowed_signers" -f $sig.Name) -ForegroundColor Red
        }
    }
    Write-Host ("Quorum Summary: {0}/{1} signatures verified." -f $Verified, $SigFiles.Count) -ForegroundColor Cyan
} else {
    Write-Host "[SKIP] Run Invoke-DoozyWitnessSentinel.ps1 first to generate DOOZY_WITNESS_MASTER_SEAL.json." -ForegroundColor Yellow
}

# 2. Cross-Workspace .sha256 Sidecar Audit
Write-Host "`n=== 2. AUDITING ALL .SHA256 SIDECARS ACROSS 3 WORKSPACES ===" -ForegroundColor Cyan
$Workspaces = @($BioDir, $CoreDir, $TronDir)
$PassCount = 0; $FailCount = 0

foreach ($ws in $Workspaces) {
    if (-not (Test-Path -LiteralPath $ws)) { continue }
    $Sidecars = Get-ChildItem -LiteralPath $ws -Filter "*.sha256" -File
    foreach ($sc in $Sidecars) {
        $TargetFile = $sc.FullName -replace '\.sha256$', ''
        if (Test-Path -LiteralPath $TargetFile) {
            $Actual   = (Get-FileHash -LiteralPath $TargetFile -Algorithm SHA256).Hash.ToLowerInvariant()
            $Recorded = ((Get-Content -LiteralPath $sc.FullName -Raw).Trim() -split '\s+')[0].ToLowerInvariant() -replace '^0x',''
            if ($Actual -eq $Recorded) {
                $PassCount++
            } else {
                $FailCount++
                Write-Host ("[MISMATCH] {0} | Actual: {1} | Recorded: {2}" -f $sc.Name, $Actual, $Recorded) -ForegroundColor Red
            }
        }
    }
}
Write-Host ("[SHA-256 AUDIT] Passed: {0} | Mismatched: {1}" -f $PassCount, $FailCount) -ForegroundColor $(if ($FailCount -eq 0) { "Green" } else { "Red" })

# 3. Register Hourly Scheduled Task for Invoke-DoozyWitnessSentinel.ps1
if ($RegisterScheduledTask) {
    Write-Host "`n=== 3. REGISTERING HOURLY DOOZY SENTINEL TASK ===" -ForegroundColor Cyan
    $SentinelScript = Join-Path $BioDir "Invoke-DoozyWitnessSentinel.ps1"
    $TaskName       = "BioMerkleOracle-Doozy-Sentinel"
    $Action         = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$SentinelScript`""
    $Trigger        = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(2) -RepetitionInterval (New-TimeSpan -Hours 1)
    $Principal      = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType S4U -RunLevel Highest
    Register-ScheduledTask -TaskName $TaskName -Action $Action -Trigger $Trigger -Principal $Principal -Force | Out-Null
    Write-Host ("[SCHEDULED] Task '{0}' active (runs hourly with Highest privileges)." -f $TaskName) -ForegroundColor Green
}

# 4. Export Cold-Storage Git Bundles for All 3 Repositories
if ($CreateColdBundles) {
    Write-Host "`n=== 4. EXPORTING COLD-STORAGE GIT BUNDLES ===" -ForegroundColor Cyan
    $Ts        = (Get-Date).ToUniversalTime().ToString("yyyyMMdd-HHmmss")
    $BackupDir = Join-Path $BioDir ("_cold_bundles_{0}" -f $Ts)
    New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null

    foreach ($ws in $Workspaces) {
        if (Test-Path (Join-Path $ws ".git")) {
            $RepoName   = Split-Path $ws -Leaf
            $BundleFile = Join-Path $BackupDir ("{0}-{1}.bundle" -f $RepoName, $Ts)
            Push-Location $ws
            git bundle create $BundleFile --all 2>$null
            Pop-Location
            Write-Host ("[BUNDLED] {0}" -f $BundleFile) -ForegroundColor Green
        }
    }
}


