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
    [string]$OracleDir  = "C:\Users\xyoai\BioMerkleOracle",
    [string]$PackageDir = "C:\SPACE\deploy_package",
    [switch]$Push
)

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$Sha256    = [System.Security.Cryptography.SHA256]::Create()

function Get-BytesSha256Hex {
    param([Parameter(Mandatory)][byte[]]$Bytes)
    return ([System.BitConverter]::ToString($Sha256.ComputeHash($Bytes)) -replace "-", "").ToUpperInvariant()
}

function Write-Utf8Lf {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Text)
    $norm = ($Text -replace "`r`n", "`n").TrimEnd("`n") + "`n"
    [System.IO.File]::WriteAllText($Path, $norm, $Utf8NoBom)
}

try {
    # 1. AST Syntax Check Across All .ps1 Scripts
    Write-Host "`n=== 1. AST SYNTAX CHECK ===" -ForegroundColor Cyan
    $ps1Files = @(Get-ChildItem -LiteralPath $OracleDir -Filter "*.ps1" -File)
    $astErrors = 0
    foreach ($f in $ps1Files) {
        $tokens = $null; $errs = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errs)
        if ($errs -and $errs.Count -gt 0) {
            Write-Host "[AST FAIL] $($f.Name): $($errs[0].Message)" -ForegroundColor Red
            $astErrors += $errs.Count
        }
    }
    if ($astErrors -gt 0) { throw "Aborting: $astErrors AST syntax error(s) found." }
    Write-Host "[OK] $($ps1Files.Count) PowerShell scripts parsed with 0 errors." -ForegroundColor Green

    # 2. Refresh evm_audit_chain.jsonl.sha256 Sidecar (LF)
    Write-Host "`n=== 2. SYNCING AUDIT CHAIN RECEIPT ===" -ForegroundColor Cyan
    $chainPath = Join-Path -Path $OracleDir -ChildPath "evm_audit_chain.jsonl"
    if (Test-Path -LiteralPath $chainPath -PathType Leaf) {
        $chainRaw  = ([System.IO.File]::ReadAllText($chainPath) -replace "`r`n", "`n").TrimEnd("`n") + "`n"
        [System.IO.File]::WriteAllText($chainPath, $chainRaw, $Utf8NoBom)
        $chainHash = Get-BytesSha256Hex -Bytes ([System.IO.File]::ReadAllBytes($chainPath))
        Write-Utf8Lf -Path "$chainPath.sha256" -Text "$chainHash  evm_audit_chain.jsonl"
        Write-Host "[OK] evm_audit_chain.jsonl -> $chainHash" -ForegroundColor Green
    }

    # 3. Audit Every .sha256 Receipt Across Both Repos
    Write-Host "`n=== 3. FULL MULTI-REPO RECEIPT AUDIT ===" -ForegroundColor Cyan
    $passCount = 0
    $failCount = 0
    $auditRows = New-Object System.Collections.Generic.List[object]

    foreach ($repo in @($OracleDir, $PackageDir)) {
        if (-not (Test-Path -LiteralPath $repo -PathType Container)) { continue }
        $repoLabel = Split-Path -Path $repo -Leaf
        $sidecars  = @(Get-ChildItem -LiteralPath $repo -Filter "*.sha256" -File | Sort-Object Name)

        foreach ($sc in $sidecars) {
            $line = ([System.IO.File]::ReadAllText($sc.FullName)).Trim()
            if ($line -match '^([A-Fa-f0-9]{64})\s+\*?(.+)$') {
                $expected   = $matches[1].ToUpperInvariant()
                $targetName = $matches[2].Trim()
                $targetPath = Join-Path -Path $repo -ChildPath $targetName

                $actual = if (Test-Path -LiteralPath $targetPath -PathType Leaf) {
                    Get-BytesSha256Hex -Bytes ([System.IO.File]::ReadAllBytes($targetPath))
                } else { "MISSING" }

                $ok = ($actual -eq $expected)
                if ($ok) { $passCount++ } else { $failCount++ }

                $auditRows.Add([PSCustomObject]@{
                    Repo    = $repoLabel
                    Target  = $targetName
                    Status  = if ($ok) { "PASS" } else { "FAIL" }
                    Sha256  = if ($actual.Length -ge 16) { $actual.Substring(0, 16) + "..." } else { $actual }
                })
            }
        }
    }

    $auditRows | Format-Table -AutoSize
    if ($failCount -gt 0) {
        throw "Verification halted: $failCount receipt(s) failed."
    }

    # 4. Commit Refreshed Sidecar, Create Verified Git Bundle & Optionally Push
    Write-Host "=== 4. GIT COMMIT, BUNDLE & RELEASE SUMMARY ===" -ForegroundColor Cyan
    Push-Location -LiteralPath $OracleDir
    try {
        git add -- evm_audit_chain.jsonl evm_audit_chain.jsonl.sha256
        if (@(git diff --cached --name-only).Count -gt 0) {
            git commit -m "chore(receipt): verify all $passCount/$($passCount + $failCount) sha256 receipts"
            if ($LASTEXITCODE -ne 0) { throw "Git commit failed." }
        }

        $finalHead = (git rev-parse HEAD).Trim()
        $latestTag = @(git tag --sort=-creatordate | Select-Object -First 1)
        $bundleOut = Join-Path -Path $env:TEMP -ChildPath "BioMerkleOracle_FINAL.bundle"

        git bundle create $bundleOut --all
        if ($LASTEXITCODE -ne 0) { throw "Git bundle creation failed." }
        git bundle verify $bundleOut | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Git bundle verification failed." }

        $bundleSha = Get-BytesSha256Hex -Bytes ([System.IO.File]::ReadAllBytes($bundleOut))
        $pushState = "DRY_RUN (Pass -Push to upload to origin)"

        if ($Push) {
            git push origin main --follow-tags
            if ($LASTEXITCODE -ne 0) { throw "Git push to origin failed." }
            $pushState = "PUSHED_TO_ORIGIN"
        }

        [PSCustomObject]@{
            FinalHead    = $finalHead
            LatestTag    = if ($latestTag.Count -gt 0) { $latestTag[0] } else { "NONE" }
            ReceiptsPass = "$passCount / $($passCount + $failCount)"
            BundlePath   = $bundleOut
            BundleSha256 = $bundleSha
            RemoteSync   = $pushState
        } | Format-List
    }
    finally {
        Pop-Location
    }
}
finally {
    $Sha256.Dispose()
}

