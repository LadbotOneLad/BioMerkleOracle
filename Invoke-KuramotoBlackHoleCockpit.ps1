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
    [string]$BaseDir = "",
    [string]$ComPort = "COM6",
    [int]$BaudRate = 115200,
    [int]$RefreshMs = 75
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

if ([string]::IsNullOrWhiteSpace($BaseDir) -or -not (Test-Path -LiteralPath $BaseDir)) {
    $BaseDir = (Get-Location).Path
}

$OutDir = Join-Path $BaseDir "signed_kuramoto_states"
if (-not (Test-Path -LiteralPath $OutDir)) {
    New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
}

function Get-Sha256Hex {
    param([string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { $Text = "NULL" }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
        return ([System.BitConverter]::ToString($sha.ComputeHash($bytes))).Replace("-", "").ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
}

# 1. Real Windows CNG ECDSA (NIST P-256) Validator Keypair
$KeyFile = Join-Path $OutDir "validator_ecdsa_key.xml"
$Ecdsa = New-Object System.Security.Cryptography.ECDsaCng(256)
$Ecdsa.HashAlgorithm = [System.Security.Cryptography.CngAlgorithm]::Sha256

if (Test-Path -LiteralPath $KeyFile) {
    $xml = Get-Content -LiteralPath $KeyFile -Raw -Encoding UTF8
    $Ecdsa.FromXmlString($xml)
} else {
    $xml = $Ecdsa.ToXmlString($true)
    Set-Content -Path $KeyFile -Value $xml -Encoding UTF8
}

$PubKeyBytes = $Ecdsa.ExportSubjectPublicKeyInfo()
$ValidatorAddr = "0x" + (Get-Sha256Hex -Text ([Convert]::ToBase64String($PubKeyBytes))).Substring(0, 40)

# 2. Local Git HEAD Witness Check (Read-Only)
$GitHead = "NO_GIT_REPO"
try {
    $ghOut = git rev-parse HEAD 2>$null
    if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($ghOut)) {
        $GitHead = $ghOut.Trim()
    }
} catch { }

# 3. Kuramoto Phase-Coupling Calculation
$MicroDeltas = @(0.052, 0.034, 0.075)
$MacroDelta  = 0.150
$PhaseSum = 0.0
foreach ($delta in $MicroDeltas) {
    $PhaseSum += [Math]::Sin($delta)
}
$KuramotoPhase = ($PhaseSum * $MacroDelta) % (2.0 * [Math]::PI)

# 4. Concurrent Live Web Scrapers (4 Background Runspaces)
$CrawlerTargets = @(
    @{ Id = 1; Name = "HackerNews";    Url = "https://ycombinator.com"; Type = "HTML_HN" },
    @{ Id = 2; Name = "GitHub-Trend";  Url = "https://github.com";  Type = "HTML_GH" },
    @{ Id = 3; Name = "Wiki-Random";   Url = "https://wikipedia.org"; Type = "JSON_WIKI" },
    @{ Id = 4; Name = "ETH-Price-AUD"; Url = "https://coingecko.com"; Type = "JSON_ETH" }
)

$CrawlStore = [hashtable]::Synchronized(@{})
foreach ($ct in $CrawlerTargets) {
    $CrawlStore[$ct.Id] = @{
        Id        = $ct.Id
        Name      = $ct.Name
        Headline  = "Initializing HTTP crawler..."
        Cid       = (Get-Sha256Hex -Text "INIT-$($ct.Name)")
        Status    = "INIT"
        UpdatedAt = (Get-Date).ToString("HH:mm:ss")
    }
}

$Cts = New-Object System.Threading.CancellationTokenSource
$Pool = [runspacefactory]::CreateRunspacePool(1, $CrawlerTargets.Count)
$Pool.Open()

$ScraperWorker = {
    param([hashtable]$Target, [hashtable]$Store, [System.Threading.CancellationToken]$Token)
    [Net.ServicePointManager]::SecurityProtocol = [Net.Security.Cryptography.Tls12]

    function Local-Sha256([string]$s) {
        $sha = [System.Security.Cryptography.SHA256]::Create()
        try {
            $b = [System.Text.Encoding]::UTF8.GetBytes($s)
            return ([System.BitConverter]::ToString($sha.ComputeHash($b))).Replace("-", "").ToLowerInvariant()
        } finally {
            $sha.Dispose()
        }
    }

    $wc = New-Object System.Net.WebClient
    $wc.Encoding = [System.Text.Encoding]::UTF8
    $wc.Headers.Add("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) BioMerkleCrawler/1.0")

    while (-not $Token.IsCancellationRequested) {
        try {
            $raw = $wc.DownloadString($Target.Url)
            $extracted = ""

            if ($Target.Type -eq "HTML_HN") {
                $m = [regex]::Match($raw, '<span class="titleline"><a[^>]*>([^<]+)</a>')
                if ($m.Success) { $extracted = [System.Net.WebUtility]::HtmlDecode($m.Groups[1].Value).Trim() }
            } elseif ($Target.Type -eq "HTML_GH") {
                $m = [regex]::Match($raw, '<h2 class="h3 lh-condensed">\s*<a[^>]*href="/([^"]+)"')
                if ($m.Success) { $extracted = "Repo: " + $m.Groups[1].Value.Trim() }
            } elseif ($Target.Type -eq "JSON_WIKI") {
                $obj = $raw | ConvertFrom-Json
                if ($null -ne $obj.title) { $extracted = "Wiki: $($obj.title)" }
            } elseif ($Target.Type -eq "JSON_ETH") {
                $obj = $raw | ConvertFrom-Json
                if ($null -ne $obj.ethereum) {
                    $extracted = "ETH: `$$($obj.ethereum.usd) USD | `$$($obj.ethereum.aud) AUD"
                }
            }

            if ([string]::IsNullOrWhiteSpace($extracted)) {
                $extracted = "Fetched $($raw.Length) bytes from $($Target.Name)"
            }

            $cid = Local-Sha256 "$($Target.Name)|$extracted|$((Get-Date).ToString('o'))"
            $Store[$Target.Id] = @{
                Id        = $Target.Id
                Name      = $Target.Name
                Headline  = $extracted
                Cid       = $cid
                Status    = "OK"
                UpdatedAt = (Get-Date).ToString("HH:mm:ss")
            }
        } catch {
            $errMsg = $_.Exception.Message
            if ($errMsg.Length -gt 48) { $errMsg = $errMsg.Substring(0, 48) }
            $Store[$Target.Id] = @{
                Id        = $Target.Id
                Name      = $Target.Name
                Headline  = "Retry ($errMsg)"
                Cid       = $Store[$Target.Id].Cid
                Status    = "WAIT"
                UpdatedAt = (Get-Date).ToString("HH:mm:ss")
            }
        }

        for ($w = 0; $w -lt 80; $w++) {
            if ($Token.IsCancellationRequested) { break }
            Start-Sleep -Milliseconds 100
        }
    }
    $wc.Dispose()
}

$Jobs = foreach ($ct in $CrawlerTargets) {
    $ps = [powershell]::Create().AddScript($ScraperWorker).AddArgument($ct).AddArgument($CrawlStore).AddArgument($Cts.Token)
    $ps.RunspacePool = $Pool
    @{ Instance = $ps; Handle = $ps.BeginInvoke() }
}

# 5. Safe COM6 Serial Port Initialization (Only opens if physical port exists)
$SerialPort = $null
$ComStatus = "OFFLINE (No $ComPort detected)"
if ([System.IO.Ports.SerialPort]::GetPortNames() -contains $ComPort) {
    try {
        $SerialPort = New-Object System.IO.Ports.SerialPort($ComPort, $BaudRate, [System.IO.Ports.Parity]::None, 8, [System.IO.Ports.StopBits]::One)
        $SerialPort.Open()
        $ComStatus = "ONLINE ($ComPort @ $BaudRate baud)"
    } catch {
        $ComStatus = "BUSY/ERROR ($ComPort)"
        $SerialPort = $null
    }
}

try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $Host.UI.RawUI.CursorSize = 0
} catch { }
Clear-Host

$Esc = [char]27
$ResetAnsi = "$Esc[0m"
$PurpleSpectrum = @(53, 54, 55, 56, 57, 91, 92, 93, 128, 129, 135, 141, 177, 213, 219, 231)
$Glyphs = " .:-=+*#%@"

$OrigCtrlC = [Console]::TreatControlCAsInput
[Console]::TreatControlCAsInput = $true

$Latest = @{
    Tick          = [int64]0
    Cr            = 0.0
    Ci            = 0.0
    DopplerShift  = 1.0
    KuramotoPhase = [Math]::Round($KuramotoPhase, 6)
    StateRoot     = ("0" * 64)
    Signature     = ""
    Verified      = $false
    Crawls        = @()
    AsciiFrame    = @()
}

try {
    $tick = [int64]0
    $theta = 0.0
    $width = 64
    $height = 18
    $sb = New-Object System.Text.StringBuilder 24576

    $rs = 1.0
    $rPhoton = 1.5 * $rs
    $bCrit = 2.598076 * $rs
    $betaDisk = 0.52
    $gammaLorentz = 1.0 / [Math]::Sqrt(1.0 - ($betaDisk * $betaDisk))

    while ($true) {
        if ([Console]::KeyAvailable) {
            $k = [Console]::ReadKey($true)
            if (($k.Modifiers -band [ConsoleModifiers]::Control -and $k.Key -eq [ConsoleKey]::C) -or
                $k.KeyChar -eq [char]3 -or
                $k.Key -eq [ConsoleKey]::Escape) {
                break
            }
        }

        $tick++
        $cr = 0.7885 * [Math]::Cos($theta + $KuramotoPhase)
        $ci = 0.7885 * [Math]::Sin($theta + $KuramotoPhase)
        $maxIter = 24

        $plainLines = New-Object string[] $height
        $coloredLines = New-Object string[] $height
        $peakDoppler = 1.0

        $halfW = $width / 2.0
        $halfH = $height / 2.0

        for ($py = 0; $py -lt $height; $py++) {
            $rowSb = New-Object System.Text.StringBuilder 512
            $plainChars = New-Object char[] $width
            [void]$rowSb.Append("$Esc[38;5;240m|$ResetAnsi")

            $by = ($py - $halfH) / ($halfH * 0.26)

            for ($px = 0; $px -lt $width; $px++) {
                $bx = ($px - $halfW) / ($halfW * 0.24)
                $bImpact = [Math]::Sqrt($bx * $bx + $by * $by)

                if ($bImpact -lt ($bCrit * 0.62)) {
                    $plainChars[$px] = ' '
                    [void]$rowSb.Append(' ')
                    continue
                }

                $invB = $rs / [Math]::Max(0.1, $bImpact)
                $deflection = (2.0 * $invB) + (2.94524 * $invB * $invB)
                $phi = [Math]::Atan2($by, $bx) + $deflection + ($theta * 0.4)

                $diskInclinedY = $by * 3.4
                $diskDist = [Math]::Sqrt($bx * $bx + $diskInclinedY * $diskInclinedY)
                $isPhotonRing = ([Math]::Abs($bImpact - ($bCrit * 0.68)) -lt 0.22)
                $isAccretionDisk = ($diskDist -ge ($rPhoton * 1.05)) -and ($diskDist -le ($bCrit * 1.65))


$cosApproach = -$bx / [Math]::Max(0.05, $bImpact)
$dopplerG = 1.0 / ($gammaLorentz * (1.0 - ($betaDisk * $cosApproach)))
if ($dopplerG -gt $peakDoppler) { $peakDoppler = $dopplerG }
if ($isPhotonRing -or $isAccretionDisk) {
$spiral = [Math]::Sin((3.0 * $phi) - ($bImpact * 2.2) - ($theta * 2.0))
$intensity = (($dopplerG - 0.55) * 0.75) + (($spiral + 1.0) * 0.25)
if ($isPhotonRing) { $intensity += 0.35 }
$normI = [Math]::Max(0.0, [Math]::Min(0.999, $intensity))
$gIdx = [int][Math]::Floor($normI * $Glyphs.Length)
$cIdx = [int][Math]::Floor($normI * $PurpleSpectrum.Count)
$ch = $Glyphs[$gIdx]
$ansiCol = $PurpleSpectrum[$cIdx]
$plainChars[$px] = $ch
[void]$rowSb.Append("$Esc[38;5;${ansiCol}m$ch")
} else {
$lensScale = 1.0 - (0.38 * $invB)
$zx = ($bx * $lensScale) * 0.42
$zy = ($by * $lensScale) * 0.42
$iter = 0
while (($zx * $zx + $zy * $zy -le 4.0) -and ($iter -lt $maxIter)) {
$tmp = $zx * $zx - $zy * $zy + $cr
$zy = 2.0 * $zx * $zy + $ci
$zx = $tmp
$iter++
}
if ($iter -eq $maxIter) {
$plainChars[$px] = ' '
[void]$rowSb.Append(' ')
} else {
$ch = $Glyphs[($iter + $tick) % $Glyphs.Length]
$cIdx = ($iter * 2 + [int]($deflection * 3)) % ($PurpleSpectrum.Count - 3)
$ansiCol = $PurpleSpectrum[$cIdx]
$plainChars[$px] = $ch
[void]$rowSb.Append("$Esc[38;5;${ansiCol}m$ch")
}
}
}
[void]$rowSb.Append("$ResetAnsi$Esc[38;5;240m|$ResetAnsi")
$plainLines[$py] = -join $plainChars
$coloredLines[$py] = $rowSb.ToString()
}
$crawlSnapshot = for ($i = 1; $i -le $CrawlerTargets.Count; $i++) { $CrawlStore[$i] }
$crawlCids = ($crawlSnapshot | ForEach-Object { $_.Cid }) -join "|"
$frameDigest = Get-Sha256Hex -Text ($plainLines -join "`n")
$stateRoot = Get-Sha256Hex -Text "KURAMOTO-BH-JULIA|ADDR:$ValidatorAddr|GIT:$GitHead|PHI:$($KuramotoPhase.ToString('F6'))|TICK:$tick|CRAWL:$crawlCids|FRAME:$frameDigest"
$payloadBytes = [System.Text.Encoding]::UTF8.GetBytes($stateRoot)
$sigBytes = $Ecdsa.SignData($payloadBytes)
$isValid = $Ecdsa.VerifyData($payloadBytes, $sigBytes)
$sigHex = ([System.BitConverter]::ToString($sigBytes)).Replace("-", "").ToLowerInvariant()
# Transmit JSON telemetry packet over COM6 every 20 frames if serial port is open
if ($null -ne $SerialPort -and $SerialPort.IsOpen -and ($tick % 20 -eq 0)) {
try {
$txJson = (@{
node = "ROBUMODOE_SYNC_NODE"
band = "40MHz"
baud = $BaudRate
calculated_phase = $KuramotoPhase.ToString("F6")
commit_witness = $GitHead
state_roothash = $stateRoot
} | ConvertTo-Json -Compress) + "`n"
$txBytes = [System.Text.Encoding]::UTF8.GetBytes($txJson)
$SerialPort.Write($txBytes, 0, $txBytes.Length)
} catch { }
}
$Latest.Tick         = $tick
$Latest.Cr           = [Math]::Round($cr, 6)
$Latest.Ci           = [Math]::Round($ci, 6)
$Latest.DopplerShift = [Math]::Round($peakDoppler, 4)
$Latest.StateRoot    = $stateRoot
$Latest.Signature    = $sigHex
$Latest.Verified     = $isValid
$Latest.Crawls       = $crawlSnapshot
$Latest.AsciiFrame   = $plainLines
[void]$sb.Clear()
[void]$sb.Append("$Esc[H")
[void]$sb.AppendLine("$Esc[38;5;135m=== KURAMOTO PHASE + BLACK HOLE JULIA + COM6 + ECDSA COCKPIT (Ctrl+C) ===$ResetAnsi")
[void]$sb.AppendLine(("$Esc[38;5;213mValidator : {0} | ECDSA Valid: {1} | Frame #{2}$ResetAnsi" -f $ValidatorAddr, $isValid, $tick))
[void]$sb.AppendLine(("$Esc[38;5;141mKuramoto  : Phi={0:F6} rad [0.052,0.034,0.075] | Serial: {1}$ResetAnsi" -f $KuramotoPhase, $ComStatus))
[void]$sb.AppendLine(("$Esc[38;5;177mGit HEAD  : {0} | Doppler g_max={1:F3}x$ResetAnsi" -f $GitHead, $peakDoppler))
[void]$sb.AppendLine("$Esc[38;5;93mState Root: $stateRoot$ResetAnsi")
[void]$sb.AppendLine("$Esc[38;5;201mECDSA Sig : $($sigHex.Substring(0,64))...$ResetAnsi")
[void]$sb.AppendLine("$Esc[38;5;240m+" + ("-" * $width) + "+$ResetAnsi")
for ($py = 0; $py -lt $height; $py++) {
[void]$sb.AppendLine($coloredLines[$py])
}
[void]$sb.AppendLine("$Esc[38;5;240m+" + ("-" * $width) + "+$ResetAnsi")
[void]$sb.AppendLine("$Esc[38;5;177m--- Live Concurrent Web Scrapers & Crawlers (Merkle Attested) ---$ResetAnsi")
foreach ($cItem in $crawlSnapshot) {
$cCol = if ($cItem.Status -eq "OK") { "$Esc[38;5;219m" } else { "$Esc[38;5;250m" }
$titleClean = $cItem.Headline
if ($titleClean.Length -gt 48) { $titleClean = $titleClean.Substring(0, 48) }
$rowTxt = ("[{0}] {1,-13} | {2,-48} [cid:{3}]" -f $cItem.UpdatedAt, $cItem.Name, $titleClean, $cItem.Cid.Substring(0,8))
[void]$sb.AppendLine("$cCol$rowTxt$ResetAnsi")
}
$theta += 0.055
Start-Sleep -Milliseconds $RefreshMs
}
} finally {
[Console]::TreatControlCAsInput = $OrigCtrlC
if ($null -ne $SerialPort) {
try { if ($SerialPort.IsOpen) { $SerialPort.Close() }; $SerialPort.Dispose() } catch { }
}
$Cts.Cancel()
foreach ($j in $Jobs) {
try { [void]$j.Instance.EndInvoke($j.Handle) } catch { }
$j.Instance.Dispose()
}
$Pool.Close()
$Pool.Dispose()
$Cts.Dispose()
try { $Host.UI.RawUI.CursorSize = 25 } catch { }
$stamp = (Get-Date).ToUniversalTime().ToString("yyyyMMdd_HHmmssZ")
$outFile = Join-Path $OutDir "SIGNED_KURAMOTO_BLACKHOLE_$stamp.json"
$receipt = [ordered]@{
standard          = "KURAMOTO-BLACKHOLE-JULIA-ECDSA-PS51-v1"
signed_at_utc     = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
validator_address = $ValidatorAddr
git_commit_head   = $GitHead
serial_port_state = $ComStatus
kuramoto_coupling = [ordered]@{
micro_deltas     = $MicroDeltas
macro_limit      = $MacroDelta
calculated_phase = $Latest.KuramotoPhase
}
signature_valid   = $Latest.Verified
state_roothash    = $Latest.StateRoot
ecdsa_signature   = $Latest.Signature
web_crawler_feed  = $Latest.Crawls
ascii_frame       = $Latest.AsciiFrame
}
$receipt | ConvertTo-Json -Depth 5 | Set-Content -Path $outFile -Encoding UTF8
$Ecdsa.Dispose()
Write-Host "`n==========================================================================" -ForegroundColor Magenta
Write-Host "  KURAMOTO + BLACK HOLE + COM6 + ECDSA RECEIPT SEALED (Ctrl+C Clean Exit)" -ForegroundColor Cyan
Write-Host "  Validator Addr  : $ValidatorAddr | Git HEAD: $GitHead" -ForegroundColor Yellow
Write-Host "  State RootHash  : $($Latest.StateRoot)" -ForegroundColor White
Write-Host "  Kuramoto Phase  : $($Latest.KuramotoPhase) rad | Serial: $ComStatus" -ForegroundColor Magenta
Write-Host "  Saved Receipt   : $outFile" -ForegroundColor Cyan
Write-Host "==========================================================================" -ForegroundColor Magenta
}

