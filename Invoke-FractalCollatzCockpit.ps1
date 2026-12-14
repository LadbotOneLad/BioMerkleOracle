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
    [string]$ReportDir = "",
    [int]$RefreshMs = 75
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "SilentlyContinue"

if ([string]::IsNullOrWhiteSpace($ReportDir) -or -not (Test-Path -LiteralPath $ReportDir)) {
    $ReportDir = (Get-Location).Path
}

try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $Host.UI.RawUI.CursorSize = 0
} catch { }
Clear-Host

$Esc = [char]27
$ResetAnsi = "$Esc[0m"
$Palette = @(37, 51, 46, 34, 44, 226, 214, 201, 231, 250, 33, 21, 129, 196)
$Glyphs = " .:-=+*#%@"

function Get-Sha256Hex {
    param([string]$InputText)
    if ([string]::IsNullOrEmpty($InputText)) { $InputText = "AUDIT" }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($InputText)
        $hash = $sha.ComputeHash($bytes)
        return ([System.BitConverter]::ToString($hash)).Replace("-", "").ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
}

# --- Generalized 3n + 7 Trajectory Solver ---
function Get-Collatz3nPlus7 {
    param([int64]$Seed)
    [int64]$n = [Math]::Max([int64]1, $Seed)
    [int64]$peak = $n
    $steps = 0
    $visited = New-Object 'System.Collections.Generic.HashSet[int64]'
    $pathPreview = New-Object 'System.Collections.Generic.List[int64]'

    while ($steps -lt 120 -and -not $visited.Contains($n)) {
        [void]$visited.Add($n)
        if ($pathPreview.Count -lt 6) { $pathPreview.Add($n) }
        if ($n -gt $peak) { $peak = $n }
        if ($n -eq 1) { break }

        if (($n % 2) -eq 0) {
            $n = [int64]($n / 2)
        } else {
            if ($n -gt 3000000000000000000) { break }
            $n = (3 * $n) + 7
        }
        $steps++
    }

    $outcome = if ($n -eq 1) { "CONVERGED(1)" } elseif ($visited.Contains($n)) { "LOOP($n)" } else { "MAX_STEPS" }
    return @{
        Seed    = $Seed
        Steps   = $steps
        Peak    = $peak
        Outcome = $outcome
        Trail   = ($pathPreview -join "->")
    }
}

# --- Background Concurrent Endpoint & DNS Health Probes ---
$Targets = @(
    @{ Id = 1; Name = "Cloudflare DNS";   Host = "1.1.1.1";       Port = 443 },
    @{ Id = 2; Name = "Google DNS";       Host = "8.8.8.8";       Port = 443 },
    @{ Id = 3; Name = "GitHub Host";      Host = "github.com";    Port = 443 },
    @{ Id = 4; Name = "Unstoppable Web";  Host = "34.68.218.70";  Port = 443 }
)

$ProbeStore = [hashtable]::Synchronized(@{})
foreach ($t in $Targets) {
    $ProbeStore[$t.Id] = @{
        Name      = $t.Name
        Host      = $t.Host
        Status    = "PROBING..."
        LatencyMs = 0
        LastCheck = (Get-Date).ToString("HH:mm:ss")
    }
}

$Cts = New-Object System.Threading.CancellationTokenSource
$Pool = [runspacefactory]::CreateRunspacePool(1, $Targets.Count)
$Pool.Open()

$ProbeWorker = {
    param(
        [hashtable]$Target,
        [hashtable]$Store,
        [System.Threading.CancellationToken]$Token
    )
    while (-not $Token.IsCancellationRequested) {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $tcp = New-Object System.Net.Sockets.TcpClient
        try {
            $iar = $tcp.BeginConnect($Target.Host, $Target.Port, $null, $null)
            $connected = $iar.AsyncWaitHandle.WaitOne(1500, $false)
            $sw.Stop()
            if ($connected -and $tcp.Connected) {
                $tcp.EndConnect($iar)
                $Store[$Target.Id] = @{
                    Name      = $Target.Name
                    Host      = $Target.Host
                    Status    = "ONLINE"
                    LatencyMs = $sw.ElapsedMilliseconds
                    LastCheck = (Get-Date).ToString("HH:mm:ss")
                }
            } else {
                $Store[$Target.Id] = @{
                    Name      = $Target.Name
                    Host      = $Target.Host
                    Status    = "TIMEOUT"
                    LatencyMs = 1500
                    LastCheck = (Get-Date).ToString("HH:mm:ss")
                }
            }
        } catch {
            $sw.Stop()
            $Store[$Target.Id] = @{
                Name      = $Target.Name
                Host      = $Target.Host
                Status    = "UNREACHABLE"
                LatencyMs = $sw.ElapsedMilliseconds
                LastCheck = (Get-Date).ToString("HH:mm:ss")
            }
        } finally {
            $tcp.Close()
            $tcp.Dispose()
        }
        Start-Sleep -Milliseconds 2500
    }
}

$Jobs = foreach ($t in $Targets) {
    $ps = [powershell]::Create().AddScript($ProbeWorker).AddArgument($t).AddArgument($ProbeStore).AddArgument($Cts.Token)
    $ps.RunspacePool = $Pool
    @{ Instance = $ps; Handle = $ps.BeginInvoke() }
}

$fwEnabled = (@(Get-NetFirewallProfile | Where-Object { $_.Enabled -eq $true }).Count -eq 3)
$rdpVal = (Get-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name "fDenyTSConnections").fDenyTSConnections
$rdpSafe = ($rdpVal -eq 1)
$gatewayIp = (Get-NetRoute -DestinationPrefix "0.0.0.0/0" | Sort-Object RouteMetric | Select-Object -First 1).NextHop
if ([string]::IsNullOrWhiteSpace($gatewayIp)) { $gatewayIp = "Unknown" }

$OrigCtrlC = [Console]::TreatControlCAsInput
[Console]::TreatControlCAsInput = $true

$LatestSnapshot = @{
    Tick        = [int64]0
    FractalMode = "MANDELBROT"
    RotationDeg = 0.0
    Collatz     = @{}
    MasterHash  = ("0" * 64)
    Connections = @()
    Probes      = @()
    AsciiFrame  = @()
}

try {
    $tick = [int64]0
    $angle = 0.0
    $sb = New-Object System.Text.StringBuilder 16384
    $width = 44
    $height = 20
    $xOffsets = New-Object double[] $width
    $extConns = @()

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

        if ($tick % 12 -eq 1) {
            $extConns = @(Get-NetTCPConnection -State Established |
                Where-Object { $_.RemoteAddress -notmatch '^(127\.|::1|0\.0\.0\.0|::|192\.168\.|10\.|172\.(1[6-9]|2[0-9]|3[0-1])\.)' } |
                ForEach-Object {
                    $proc = Get-Process -Id $_.OwningProcess
                    [PSCustomObject]@{
                        Process       = if ($proc) { $proc.ProcessName } else { "PID:$($_.OwningProcess)" }
                        LocalPort     = $_.LocalPort
                        RemoteAddress = $_.RemoteAddress
                        RemotePort    = $_.RemotePort
                    }
                } | Sort-Object Process, RemoteAddress)
        }

        # Alternate between Mandelbrot Set and Rotating Julia Set every 90 frames
        $isJulia = ([Math]::Floor($tick / 90) % 2) -eq 1
        $modeLabel = if ($isJulia) { "JULIA SET (z^2 + c(t))" } else { "MANDELBROT (z^2 + c)" }

        $rotAngle = $angle * 0.6
        $cosR = [Math]::Cos($rotAngle)
        $sinR = [Math]::Sin($rotAngle)
        $rotDeg = [Math]::Round((($rotAngle * 180.0 / [Math]::PI) % 360.0 + 360.0) % 360.0, 1)

        $zoom = if ($isJulia) { 1.15 } else { 1.35 + ([Math]::Sin($angle * 0.35) * 0.65) }
        $centerX = if ($isJulia) { 0.0 } else { -0.7436 + ([Math]::Cos($angle * 0.25) * 0.08) }
        $centerY = if ($isJulia) { 0.0 } else { 0.1318 + ([Math]::Sin($angle * 0.25) * 0.08) }
        $juliaCr = 0.7885 * [Math]::Cos($angle * 0.8)
        $juliaCi = 0.7885 * [Math]::Sin($angle * 0.8)
        $maxIter = 22

        $invScaleX = 1.0 / ($width * 0.34 * $zoom)
        $invScaleY = 1.0 / ($height * 0.48 * $zoom)
        $halfW = $width / 2.0
        $halfH = $height / 2.0

        for ($px = 0; $px -lt $width; $px++) {
            $xOffsets[$px] = ($px - $halfW) * $invScaleX
        }

        $plainLines = New-Object string[] $height
        $coloredFractal = New-Object string[] $height

        for ($py = 0; $py -lt $height; $py++) {
            $rowChars = New-Object char[] $width
            $dy = ($py - $halfH) * $invScaleY

            for ($px = 0; $px -lt $width; $px++) {
                $dx = $xOffsets[$px]
                $rx = $centerX + ($dx * $cosR - $dy * $sinR)
                $ry = $centerY + ($dx * $sinR + $dy * $cosR)

                if ($isJulia) {
                    $x = $rx; $y = $ry
                    $cx = $juliaCr; $cy = $juliaCi
                } else {
                    $x = 0.0; $y = 0.0
                    $cx = $rx; $cy = $ry
                }

                $iter = 0
                while (($x * $x + $y * $y -le 4.0) -and ($iter -lt $maxIter)) {
                    $xtemp = $x * $x - $y * $y + $cx
                    $y = 2.0 * $x * $y + $cy
                    $x = $xtemp
                    $iter++
                }

                if ($iter -eq $maxIter) {
                    $rowChars[$px] = ' '
                } else {
                    $gIdx = ($iter + $tick) % $Glyphs.Length
                    $rowChars[$px] = $Glyphs[$gIdx]
                }
            }

            $lineStr = -join $rowChars
            $plainLines[$py] = $lineStr
            $colorCode = $Palette[($py + $tick) % $Palette.Count]
            $coloredFractal[$py] = "$Esc[38;5;240m|$ResetAnsi$Esc[38;5;${colorCode}m$lineStr$ResetAnsi$Esc[38;5;240m|$ResetAnsi"
        }

        # Compute 3n + 7 Trajectory for current tick seed
        $collatzSeed = [int64](($tick * 2) + 1)
        $collatzData = Get-Collatz3nPlus7 -Seed $collatzSeed

        $probeList = for ($i = 1; $i -le $Targets.Count; $i++) { $ProbeStore[$i] }
        $combinedState = ($plainLines -join "") + "|" + $collatzData.Trail + "|" + ($extConns | ConvertTo-Json -Compress)

$masterHash = Get-Sha256Hex -InputText $combinedState
$LatestSnapshot.Tick        = $tick
$LatestSnapshot.FractalMode = $modeLabel
$LatestSnapshot.RotationDeg = $rotDeg
$LatestSnapshot.Collatz     = $collatzData
$LatestSnapshot.MasterHash  = $masterHash
$LatestSnapshot.Connections = $extConns
$LatestSnapshot.Probes      = $probeList
$LatestSnapshot.AsciiFrame  = $plainLines
[void]$sb.Clear()
[void]$sb.Append("$Esc[H")
[void]$sb.AppendLine("$Esc[38;5;51m=== MANDELBROT + JULIA + 3N+7 CONJECTURE & LIVE NETWORK COCKPIT (Ctrl+C) ===$ResetAnsi")
[void]$sb.AppendLine(("$Esc[38;5;226mMode: {0,-22} | Rot: {1,5:F1} deg | Gateway: {2} | FW: {3} | Frame #{4}$ResetAnsi" -f $modeLabel, $rotDeg, $gatewayIp, $fwEnabled, $tick))
[void]$sb.AppendLine("$Esc[38;5;201mCombined SHA-256 : $masterHash$ResetAnsi")
[void]$sb.AppendLine("$Esc[38;5;240m+" + ("-" * $width) + "+   +--- 3N+7 CONJECTURE & LIVE TELEMETRY ----+$ResetAnsi")
for ($r = 0; $r -lt $height; $r++) {
$left = $coloredFractal[$r]
$right = ""
if ($r -eq 0) {
$right = ("   $Esc[38;5;214m3n+7 Seed #{0,-6} | {1,-14} | Steps:{2,3}$ResetAnsi" -f $collatzData.Seed, $collatzData.Outcome, $collatzData.Steps)
} elseif ($r -eq 1) {
$right = ("   $Esc[38;5;226mPeak: {0,-10} | {1}$ResetAnsi" -f $collatzData.Peak, $collatzData.Trail)
} elseif ($r -eq 2) {
$right = "   $Esc[38;5;240m+-------------------------------------------+$ResetAnsi"
} elseif ($r -ge 3 -and $r -le 6) {
$p = $probeList[$r - 3]
$pCol = if ($p.Status -eq "ONLINE") { "$Esc[38;5;46m" } else { "$Esc[38;5;196m" }
$pStr = ("{0,-15} ({1,-12}) {2,-7} {3,4}ms" -f $p.Name, $p.Host, $p.Status, $p.LatencyMs)
$right = "   $pCol$pStr$ResetAnsi"
} elseif ($r -eq 7) {
$right = "   $Esc[38;5;240m+-------------------------------------------+$ResetAnsi"
} elseif ($r -eq 8) {
$right = "   $Esc[38;5;51m[Active External TCP: $($extConns.Count) Established]$ResetAnsi"
} elseif ($r -eq 9) {
$right = "   $Esc[38;5;250mProcess             RemoteAddress      Port$ResetAnsi"
} else {
$connIdx = $r - 10
if ($connIdx -lt $extConns.Count) {
$c = $extConns[$connIdx]
$cStr = ("{0,-19} {1,-18} {2,-5}" -f $c.Process, $c.RemoteAddress, $c.RemotePort)
$right = "   $Esc[38;5;231m$cStr$ResetAnsi"
} else {
$right = (" " * 47)
}
}
[void]$sb.AppendLine("$left$right")
}
[void]$sb.AppendLine("$Esc[38;5;240m+" + ("-" * $width) + "+   +-------------------------------------------+$ResetAnsi")
[Console]::Write($sb.ToString())
$angle += 0.07
Start-Sleep -Milliseconds $RefreshMs
}
} finally {
[Console]::TreatControlCAsInput = $OrigCtrlC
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
$outFile = Join-Path $ReportDir "FRACTAL_COLLATZ_NETWORK_$stamp.json"
$report = [ordered]@{
sealed_at_utc        = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
computer_name        = $env:COMPUTERNAME
default_gateway      = $gatewayIp
firewall_all_enabled = $fwEnabled
rdp_disabled         = $rdpSafe
combined_sha256      = $LatestSnapshot.MasterHash
fractal_mode         = $LatestSnapshot.FractalMode
rotation_deg         = $LatestSnapshot.RotationDeg
collatz_3n_plus_7    = $LatestSnapshot.Collatz
endpoint_probes      = $LatestSnapshot.Probes
active_connections   = $LatestSnapshot.Connections
ascii_fractal_art    = $LatestSnapshot.AsciiFrame
}
$report | ConvertTo-Json -Depth 4 | Set-Content -Path $outFile -Encoding UTF8
Write-Host "`nFractal, 3n+7 & Network Snapshot saved to: $outFile" -ForegroundColor Green
}

