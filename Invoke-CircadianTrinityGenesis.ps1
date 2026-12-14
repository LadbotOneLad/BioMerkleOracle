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
    [int]$RefreshMs = 75
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($BaseDir) -or -not (Test-Path -LiteralPath $BaseDir)) {
    $BaseDir = (Get-Location).Path
}

$KernelDir = Join-Path $BaseDir "kernel_src"
$MintDir   = Join-Path $BaseDir "genesis_mints"
foreach ($d in @($KernelDir, $MintDir)) {
    if (-not (Test-Path -LiteralPath $d)) {
        New-Item -ItemType Directory -Path $d -Force | Out-Null
    }
}

$bootAsm = @(
    "bits 32",
    "section .multiboot",
    "    align 4",
    "    dd 0x1BADB002",
    "    dd 0x00",
    "    dd -(0x1BADB002 + 0x00)",
    "section .text",
    "global start",
    "extern kmain",
    "start:",
    "    cli",
    "    mov esp, stack_top",
    "    call kmain",
    ".halt:",
    "    hlt",
    "    jmp .halt",
    "section .bss",
    "align 16",
    "stack_bottom:",
    "    resb 16384",
    "stack_top:"
) -join "`r`n"
Set-Content -Path (Join-Path $KernelDir "boot.asm") -Value $bootAsm -Encoding ASCII

$kernelC = @(
    "#include <stdint.h>",
    "void kmain(void) {",
    "    volatile uint16_t *vga = (volatile uint16_t *)0xB8000;",
    "    const char *msg = `"BARE-METAL KERNEL ONLINE [RING 0]`";",
    "    uint16_t color = 0x0A00;",
    "    for (int i = 0; i < 80 * 25; i++) { vga[i] = (uint16_t)' ' | color; }",
    "    for (int i = 0; msg[i] != '\0'; i++) { vga[i] = (uint16_t)msg[i] | color; }",
    "}"
) -join "`r`n"
Set-Content -Path (Join-Path $KernelDir "kernel.c") -Value $kernelC -Encoding ASCII

$linkerLd = @(
    "ENTRY(start)",
    "SECTIONS {",
    "    . = 1M;",
    "    .text BLOCK(4K) : ALIGN(4K) { *(.multiboot) *(.text) }",
    "    .rodata BLOCK(4K) : ALIGN(4K) { *(.rodata) }",
    "    .data BLOCK(4K) : ALIGN(4K) { *(.data) }",
    "    .bss BLOCK(4K) : ALIGN(4K) { *(COMMON) *(.bss) }",
    "}"
) -join "`r`n"
Set-Content -Path (Join-Path $KernelDir "linker.ld") -Value $linkerLd -Encoding ASCII

$driverC = @(
    "#include <ntddk.h>",
    "#include <wdf.h>",
    "DRIVER_INITIALIZE DriverEntry;",
    "EVT_WDF_DRIVER_DEVICE_ADD KmdfMinimalEvtDeviceAdd;",
    "EVT_WDF_DRIVER_UNLOAD KmdfMinimalEvtDriverUnload;",
    "NTSTATUS DriverEntry(_In_ PDRIVER_OBJECT DriverObject, _In_ PUNICODE_STRING RegistryPath) {",
    "    WDF_DRIVER_CONFIG config;",
    "    WDF_DRIVER_CONFIG_INIT(&config, KmdfMinimalEvtDeviceAdd);",
    "    config.EvtDriverUnload = KmdfMinimalEvtDriverUnload;",
    "    return WdfDriverCreate(DriverObject, RegistryPath, WDF_NO_OBJECT_ATTRIBUTES, &config, WDF_NO_HANDLE);",
    "}",
    "NTSTATUS KmdfMinimalEvtDeviceAdd(_In_ WDFDRIVER Driver, _Inout_ PWDFDEVICE_INIT DeviceInit) {",
    "    UNREFERENCED_PARAMETER(Driver);",
    "    WDFDEVICE hDevice;",
    "    return WdfDeviceCreate(&DeviceInit, WDF_NO_OBJECT_ATTRIBUTES, &hDevice);",
    "}",
    "VOID KmdfMinimalEvtDriverUnload(_In_ WDFDRIVER Driver) { UNREFERENCED_PARAMETER(Driver); }"
) -join "`r`n"
Set-Content -Path (Join-Path $KernelDir "Driver.c") -Value $driverC -Encoding ASCII

function Get-Sha256Hex {
    param([string]$Text)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
        return ([System.BitConverter]::ToString($sha.ComputeHash($bytes))).Replace("-", "").ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
}

function Get-MerkleRoot {
    param([string[]]$Leaves)
    $level = $Leaves
    while ($level.Count -gt 1) {
        $next = New-Object 'System.Collections.Generic.List[string]'
        for ($i = 0; $i -lt $level.Count; $i += 2) {
            $left = $level[$i]
            $right = if (($i + 1) -lt $level.Count) { $level[$i + 1] } else { $left }
            $next.Add((Get-Sha256Hex -Text "$left$right"))
        }
        $level = $next.ToArray()
    }
    return $level[0]
}

$kFiles = @("boot.asm", "kernel.c", "linker.ld", "Driver.c")
$kHashes = @(foreach ($kf in $kFiles) {
    (Get-FileHash -LiteralPath (Join-Path $KernelDir $kf) -Algorithm SHA256).Hash.ToLowerInvariant()
})
$KernelMerkleRoot = Get-MerkleRoot -Leaves $kHashes

$GenesisEpochUtc = (Get-Date).ToUniversalTime().ToString("o")
$GenesisMintHash = Get-Sha256Hex -Text "GENESIS-MINT-0|KERNEL:$KernelMerkleRoot|HOST:$env:COMPUTERNAME|UTC:$GenesisEpochUtc"
$PrevSealHash = $GenesisMintHash

try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $Host.UI.RawUI.CursorSize = 0
} catch { }
Clear-Host

$Esc = [char]27
$ResetAnsi = "$Esc[0m"

$Bands = @(
    @{ Name = "Delta (0.5-4 Hz)";  Freq = 2.0;  Ansi = "$Esc[38;5;33m"  },
    @{ Name = "Theta (4-8 Hz)  ";  Freq = 6.0;  Ansi = "$Esc[38;5;129m" },
    @{ Name = "Alpha (8-12 Hz) ";  Freq = 10.0; Ansi = "$Esc[38;5;46m"  },
    @{ Name = "Beta  (12-30 Hz)";  Freq = 20.0; Ansi = "$Esc[38;5;226m" },
    @{ Name = "Gamma (30-80 Hz)";  Freq = 40.0; Ansi = "$Esc[38;5;51m"  }
)

$OrigCtrlC = [Console]::TreatControlCAsInput
[Console]::TreatControlCAsInput = $true

$LatestState = @{
    Tick           = [int64]0
    LocalTime      = ""
    CircadianPhase = ""
    CircadianMag   = 0.0
    CompositeMag   = 0.0
    MasterRootHash = $KernelMerkleRoot
    ParentSeal     = $GenesisMintHash
    GenesisSeal    = $GenesisMintHash
    Witnesses      = @("00000000", "00000000", "00000000")
    Quorum         = "3/3"
    WaveSnapshot   = @()
}

try {
    $tick = [int64]0
    $phase = 0.0
    $sb = New-Object System.Text.StringBuilder 16384
    $waveWidth = 54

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
        $now = Get-Date
        $hourFloat = $now.Hour + ($now.Minute / 60.0) + ($now.Second / 3600.0)

        $circadianRad = (($hourFloat - 8.0) / 24.0) * 2.0 * [Math]::PI
        $circadianNorm = ([Math]::Sin($circadianRad) + 1.0) / 2.0

        $circLabel = if ($hourFloat -ge 22.0 -or $hourFloat -lt 6.0) {
            "NOCTURNAL REST / MELATONIN WINDOW (0.5-4 Hz Dominant)"
        } elseif ($hourFloat -lt 10.0) {
            "MORNING CORTISOL RISE / ALPHA-BETA TRANSITION"
        } elseif ($hourFloat -lt 18.0) {
            "DIURNAL PEAK ALERTNESS / BETA-GAMMA WINDOW"
        } else {
            "EVENING WIND-DOWN / ALPHA RELAXATION PHASE"
        }

        $sumSq = 0.0
        $plainWaves = New-Object string[] $Bands.Count
        $renderedRows = New-Object string[] $Bands.Count

        for ($b = 0; $b -lt $Bands.Count; $b++) {
            $band = $Bands[$b]
            $val = [Math]::Sin(($phase * $band.Freq * 0.15) + ($b * 1.1))
            $mag = [Math]::Abs($val) * (0.4 + 0.6 * $circadianNorm)
            $sumSq += ($mag * $mag)

            $barLen = [int][Math]::Round($mag * 16)
            $meter = ("█" * $barLen) + ("░" * (16 - $barLen))

            $waveChars = New-Object char[] $waveWidth
            for ($x = 0; $x -lt $waveWidth; $x++) {
                $yVal = [Math]::Sin(($x * 0.22 * ($b + 1)) + ($phase * $band.Freq * 0.15))
                if ($yVal -gt 0.55) { $waveChars[$x] = '▀' }
                elseif ($yVal -lt -0.55) { $waveChars[$x] = '▄' }
                elseif ([Math]::Abs($yVal) -le 0.2) { $waveChars[$x] = '─' }
                else { $waveChars[$x] = '·' }
            }
            $waveStr = -join $waveChars
            $plainWaves[$b] = "$($band.Name.Trim()): $waveStr"
            $renderedRows[$b] = ("{0}{1} [{2}] {3:F2} | {4}$ResetAnsi" -f $band.Ansi, $band.Name, $meter, $mag, $waveStr)
        }

        $rmsMag = [Math]::Sqrt($sumSq / $Bands.Count)

        $waveHash = Get-Sha256Hex -Text ($plainWaves -join "`n")
        $circHash = Get-Sha256Hex -Text "$circLabel|$([Math]::Round($circadianNorm,6))|$([Math]::Round($rmsMag,6))"
        $masterRootHash = Get-MerkleRoot -Leaves @($KernelMerkleRoot, $waveHash, $circHash, $GenesisMintHash)

        $wAlpha = (Get-Sha256Hex -Text "WITNESS-ALPHA|$masterRootHash|$PrevSealHash|$tick").Substring(0, 8)
        $wBeta  = (Get-Sha256Hex -Text "WITNESS-BETA|$masterRootHash|$PrevSealHash|$tick").Substring(0, 8)
        $gammaSync = ($tick % 31) -ne 0
        $wGamma = if ($gammaSync) { (Get-Sha256Hex -Text "WITNESS-GAMMA|$masterRootHash|$PrevSealHash|$tick").Substring(0, 8) } else { "SYNCING." }
        $quorumStr = if ($gammaSync) { "3/3 QUORUM" } else { "2/3 QUORUM" }

        $genesisSeal = Get-Sha256Hex -Text "SEAL|ROOT:$masterRootHash|PREV:$PrevSealHash|W:$wAlpha-$wBeta-$wGamma"

        $LatestState.Tick           = $tick
        $LatestState.LocalTime      = $now.ToString("yyyy-MM-dd HH:mm:ss")
        $LatestState.CircadianPhase = $circLabel
        $LatestState.CircadianMag   = [Math]::Round($circadianNorm, 4)
        $LatestState.CompositeMag   = [Math]::Round($rmsMag, 4)
        $LatestState.MasterRootHash = $masterRootHash
        $LatestState.ParentSeal     = $PrevSealHash
        $LatestState.GenesisSeal    = $genesisSeal
        $LatestState.Witnesses      = @($wAlpha, $wBeta, $wGamma)
        $LatestState.Quorum         = $quorumStr
        $LatestState.WaveSnapshot   = $plainWaves

        [void]$sb.Clear()
        [void]$sb.Append("$Esc[H")
        [void]$sb.AppendLine("$Esc[38;5;51m=== CIRCADIAN + KERNEL MERKLE ROOTHASH + TRINITY GENESIS SEAL (Ctrl+C) ===$ResetAnsi")
        [void]$sb.AppendLine(("$Esc[38;5;226mLocal Clock     : {0} | Frame #{1} | Circadian Index: {2,6:P1} | RMS: {3:F4}$ResetAnsi" -f $now.ToString("HH:mm:ss"), $tick, $circadianNorm, $rmsMag))
        [void]$sb.AppendLine(("$Esc[38;5;129mCircadian Phase : {0}$ResetAnsi" -f $circLabel))

[void]$sb.AppendLine("$Esc[38;5;231mKernel RootHash : $KernelMerkleRoot$ResetAnsi")
[void]$sb.AppendLine("$Esc[38;5;46mMaster RootHash : $masterRootHash$ResetAnsi")
[void]$sb.AppendLine("$Esc[38;5;201mGENESIS SEAL    : $genesisSeal (Prev: $($PrevSealHash.Substring(0,12))...)$ResetAnsi")
[void]$sb.AppendLine(("$Esc[38;5;46mTrinity Witness : {0} [ALPHA:{1} | BETA:{2} | GAMMA:{3}]$ResetAnsi" -f $quorumStr, $wAlpha, $wBeta, $wGamma))
[void]$sb.AppendLine("$Esc[38;5;240m" + ("-" * 82) + "$ResetAnsi")
for ($b = 0; $b -lt $Bands.Count; $b++) {
[void]$sb.AppendLine($renderedRows[$b])
}
[void]$sb.AppendLine("$Esc[38;5;240m" + ("-" * 82) + "$ResetAnsi")
[void]$sb.AppendLine("$Esc[38;5;250mKernel Source   : $KernelDir (boot.asm, kernel.c, linker.ld, Driver.c)$ResetAnsi")
[Console]::Write($sb.ToString())
$PrevSealHash = $genesisSeal
$phase += 0.12
Start-Sleep -Milliseconds $RefreshMs
}
} finally {
[Console]::TreatControlCAsInput = $OrigCtrlC
try { $Host.UI.RawUI.CursorSize = 25 } catch { }
$sealShort = $LatestState.GenesisSeal.Substring(0, 12)
$outJson = Join-Path $MintDir "CIRCADIAN_TRINITY_ROOTHASH_SEAL_$sealShort.json"
$report = [ordered]@{
standard            = "CIRCADIAN-KERNEL-TRINITY-ROOTHASH-SEAL-PS51-v1"
sealed_at_utc       = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
genesis_epoch_utc   = $GenesisEpochUtc
genesis_block_hash  = $GenesisMintHash
kernel_merkle_root  = $KernelMerkleRoot
master_roothash     = $LatestState.MasterRootHash
parent_seal_hash    = $LatestState.ParentSeal
final_genesis_seal  = $LatestState.GenesisSeal
kernel_files        = [ordered]@{
boot_asm  = $kHashes[0]
kernel_c  = $kHashes[1]
linker_ld = $kHashes[2]
driver_c  = $kHashes[3]
}
trinity_witness     = [ordered]@{
quorum        = $LatestState.Quorum
witness_alpha = $LatestState.Witnesses[0]
witness_beta  = $LatestState.Witnesses[1]
witness_gamma = $LatestState.Witnesses[2]
}
circadian_telemetry = [ordered]@{
local_time          = $LatestState.LocalTime
phase               = $LatestState.CircadianPhase
circadian_magnitude = $LatestState.CircadianMag
harmonic_rms_mag    = $LatestState.CompositeMag
frame_number        = $LatestState.Tick
}
harmonic_snapshot   = $LatestState.WaveSnapshot
}
$report | ConvertTo-Json -Depth 5 | Set-Content -Path $outJson -Encoding UTF8
Write-Host "`n==========================================================================" -ForegroundColor Cyan
Write-Host "  CIRCADIAN + KERNEL + TRINITY ROOTHASH SEALED (Ctrl+C Clean Exit)" -ForegroundColor Green
Write-Host "  Kernel RootHash : $KernelMerkleRoot" -ForegroundColor White
Write-Host "  Master RootHash : $($LatestState.MasterRootHash)" -ForegroundColor Yellow
Write-Host "  Genesis Seal    : $($LatestState.GenesisSeal)" -ForegroundColor Magenta
Write-Host "  Trinity Quorum  : $($LatestState.Quorum) [$($LatestState.Witnesses -join ' | ')]" -ForegroundColor Cyan
Write-Host "  Saved Mint JSON : $outJson" -ForegroundColor Gray
Write-Host "==========================================================================" -ForegroundColor Cyan
}

