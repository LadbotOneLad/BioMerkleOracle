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
    [string[]]$Domains = @("robdoe.com", "aiagency101.pw", "robertdoe.pw"),
    [int]$WarnDays = 30
)

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$Utf8 = New-Object System.Text.UTF8Encoding($false)
$Sha256 = [System.Security.Cryptography.SHA256]::Create()

function Get-HexSha256 {
    param([string]$Path)
    return ([System.BitConverter]::ToString($Sha256.ComputeHash([System.IO.File]::ReadAllBytes($Path))) -replace "-", "")
}

function Write-Lf {
    param([string]$Path, [string]$Content)
    $Norm = ($Content -replace "`r`n", "`n").TrimEnd("`n") + "`n"
    [System.IO.File]::WriteAllText($Path, $Norm, $Utf8)
}

function Get-LiveTlsAudit {
    param([string]$HostName, [int]$Port = 443, [int]$TimeoutMs = 8000, [int]$ThresholdDays = 30)

    $Tcp = New-Object System.Net.Sockets.TcpClient
    try {
        $Async = $Tcp.BeginConnect($HostName, $Port, $null, $null)
        if (-not $Async.AsyncWaitHandle.WaitOne($TimeoutMs, $false)) {
            return [PSCustomObject]@{
                Domain        = $HostName
                Port443Open   = $false
                TlsProtocol   = "TIMEOUT"
                DaysRemaining = 0.0
                ExpiresUtc    = "N/A"
                Issuer        = "N/A"
                SanMatch      = $false
                ChainValid    = $false
                Alert         = "WARN_TIMEOUT"
            }
        }
        $Tcp.EndConnect($Async)

        $Ssl = New-Object System.Net.Security.SslStream($Tcp.GetStream(), $false, ({ $true }))
        try {
            $Ssl.AuthenticateAsClient($HostName)
            $Cert2 = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($Ssl.RemoteCertificate)
            $Chain = New-Object System.Security.Cryptography.X509Certificates.X509Chain
            $Chain.ChainPolicy.RevocationMode = [System.Security.Cryptography.X509Certificates.X509RevocationMode]::Online
            $Chain.ChainPolicy.RevocationFlag = [System.Security.Cryptography.X509Certificates.X509RevocationFlag]::ExcludeRoot
            $ChainOk = $Chain.Build($Cert2)

            $SanExt = $Cert2.Extensions | Where-Object { $_.Oid.Value -eq "2.5.29.17" } | Select-Object -First 1
            $SanText = if ($null -ne $SanExt) { $SanExt.Format($false) } else { "" }
            $SanMatched = ($SanText -match [regex]::Escape($HostName)) -or ($Cert2.Subject -match [regex]::Escape($HostName))

            $DaysLeft = [math]::Round((($Cert2.NotAfter.ToUniversalTime() - (Get-Date).ToUniversalTime()).TotalDays), 1)
            $AlertFlag = if (-not $ChainOk) { "CHAIN_INVALID" }
                         elseif ($DaysLeft -lt $ThresholdDays) { "RENEW_SOON" }
                         else { "OK" }

            return [PSCustomObject]@{
                Domain        = $HostName
                Port443Open   = $true
                TlsProtocol   = [string]$Ssl.SslProtocol
                DaysRemaining = $DaysLeft
                ExpiresUtc    = $Cert2.NotAfter.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
                Issuer        = $Cert2.Issuer
                SanMatch      = [bool]$SanMatched
                ChainValid    = [bool]$ChainOk
                Alert         = $AlertFlag
            }
        }
        finally {
            $Ssl.Dispose()
        }
    }
    catch {
        return [PSCustomObject]@{
            Domain        = $HostName
            Port443Open   = $false
            TlsProtocol   = "ERROR"
            DaysRemaining = 0.0
            ExpiresUtc    = "N/A"
            Issuer        = $_.Exception.Message
            SanMatch      = $false
            ChainValid    = $false
            Alert         = "ERROR"
        }
    }
    finally {
        $Tcp.Dispose()
    }
}

try {
    $CertRows = foreach ($D in $Domains) {
        Get-LiveTlsAudit -HostName $D -ThresholdDays $WarnDays
    }

    $LicenseDigests = @{}
    foreach ($Lic in @("LICENSE-MIT", "LICENSE-APACHE-2.0")) {
        $LicPath = Join-Path $OracleDir $Lic
        if (Test-Path -LiteralPath $LicPath -PathType Leaf) {
            Write-Lf -Path $LicPath -Text ([System.IO.File]::ReadAllText($LicPath))
            $H = Get-HexSha256 -Path $LicPath
            Write-Lf -Path "$LicPath.sha256" -Text "$H  $Lic"
            $LicenseDigests[$Lic] = $H
        }
    }

    $AuditReportPath = Join-Path $OracleDir "tls_license_audit.json"
    $ReportObj = [PSCustomObject]@{
        audited_utc = (Get-Date).ToUniversalTime().ToString("o")
        warn_days   = $WarnDays
        certificates = $CertRows
        licenses     = $LicenseDigests
    }
    Write-Lf -Path $AuditReportPath -Text ($ReportObj | ConvertTo-Json -Depth 5)
    $ReportSha = Get-HexSha256 -Path $AuditReportPath
    Write-Lf -Path "$AuditReportPath.sha256" -Text "$ReportSha  tls_license_audit.json"

    Push-Location $OracleDir
    try {
        foreach ($F in @("LICENSE-MIT", "LICENSE-MIT.sha256", "LICENSE-APACHE-2.0", "LICENSE-APACHE-2.0.sha256", "tls_license_audit.json", "tls_license_audit.json.sha256")) {
            if (Test-Path -LiteralPath (Join-Path $OracleDir $F) -PathType Leaf) {
                git add -- $F
            }
        }
        if (@(git diff --cached --name-only).Count -gt 0) {
            git commit -m "chore(audit): seal TLS SAN/chain audit and dual open-source licenses"
        }

        $Head = (git rev-parse HEAD).Trim()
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
            event          = "tls_san_chain_and_license_audit"
            head_commit    = $Head
            audit_sha256   = $ReportSha
            prev_entry_sha = $PrevHash
        } | ConvertTo-Json -Compress

        Write-Lf -Path $ChainPath -Text ((@($Existing) + @($Entry)) -join "`n")

        if ($Push) {
            $Prev = $ErrorActionPreference; $ErrorActionPreference = "Continue"
            try { git push origin main } finally { $ErrorActionPreference = $Prev }
        }
    }
    finally { Pop-Location }

    Write-Host "=== ENHANCED TLS / SAN / CHAIN AUDIT ===" -ForegroundColor Cyan
    $CertRows | Format-Table -AutoSize
    Write-Host "=== LICENSE & AUDIT SHA-256 RECEIPTS ===" -ForegroundColor Cyan
    [PSCustomObject]@{
        MitSha256      = $LicenseDigests["LICENSE-MIT"]
        Apache2Sha256  = $LicenseDigests["LICENSE-APACHE-2.0"]
        AuditJsonSha256 = $ReportSha
        Pushed         = [bool]$Push
    } | Format-List
}
finally { $Sha256.Dispose() }

