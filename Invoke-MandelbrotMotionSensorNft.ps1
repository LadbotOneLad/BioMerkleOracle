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
param(
    [string]$AnchorSeal   = "0xf20c4c769ae9062f26cf1a3e29b2e5e41ccaa7ec61c23f569cebffbfab246c7f",
    [int]$Frames          = 16,
    [int]$DelayMs         = 95,
    [string]$OutNftJson   = "C:\Users\xyoai\BioMerkleOracle\MANDELBROT_MOTION_SENSOR_NFT.json"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-Sha256Hex {
    param([string]$InputText)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($InputText)
        return ([System.BitConverter]::ToString($sha.ComputeHash($bytes)) -replace "-", "").ToLowerInvariant()
    }
    finally { $sha.Dispose() }
}

function Get-MerkleRoot {
    param([string[]]$Leaves)
    if ($Leaves.Count -eq 0) { return (Get-Sha256Hex "") }
    $layer = New-Object System.Collections.Generic.List[string]
    foreach ($leaf in $Leaves) { $layer.Add((Get-Sha256Hex $leaf)) }
    while ($layer.Count -gt 1) {
        $nextLayer = New-Object System.Collections.Generic.List[string]
        for ($i = 0; $i -lt $layer.Count; $i += 2) {
            $left = $layer[$i]
            $right = if (($i + 1) -lt $layer.Count) { $layer[$i + 1] } else { $left }
            $nextLayer.Add((Get-Sha256Hex ($left + $right)))
        }
        $layer = $nextLayer
    }
    return $layer[0]
}

$Width   = 80
$Height  = 30
$MaxIter = 36
$Chars   = " .:-=+*#%@"

$FrameRoots   = New-Object System.Collections.Generic.List[string]
$FrameObjects = New-Object System.Collections.Generic.List[object]

for ($f = 0; $f -lt $Frames; $f++) {
    $theta  = (2.0 * [Math]::PI * $f) / $Frames
    $arcSec = [int][Math]::Round(($f / $Frames) * 1296000)

    # Smooth Mandelbrot Seahorse Valley zoom & sensor radar sweep
    $zoom   = 1.0 + 0.35 * [Math]::Sin($theta)
    $centerRe = -0.7436 + 0.04 * [Math]::Cos($theta)
    $centerIm =  0.1318 + 0.04 * [Math]::Sin($theta)

    $minRe = $centerRe - (1.45 / $zoom)
    $maxRe = $centerRe + (1.45 / $zoom)
    $minIm = $centerIm - (0.95 / $zoom)
    $maxIm = $centerIm + (0.95 / $zoom)

    # Expanding PIR / mmWave motion sensor radar ring
    $radarRadius = 0.15 + 1.15 * (($f % $Frames) / [double]$Frames)
    $radarAngle  = $theta

    $lines = New-Object System.Collections.Generic.List[string]
    for ($y = 0; $y -lt $Height; $y++) {
        $cIm = $maxIm - ($y / ($Height - 1)) * ($maxIm - $minIm)
        $ny  = (($y / ($Height - 1)) * 2.0) - 1.0
        $sb  = New-Object System.Text.StringBuilder

        for ($x = 0; $x -lt $Width; $x++) {
            $cRe = $minRe + ($x / ($Width - 1)) * ($maxRe - $minRe)
            $nx  = (($x / ($Width - 1)) * 2.0) - 1.0

            $zRe = 0.0; $zIm = 0.0; $iter = 0
            while (($zRe * $zRe + $zIm * $zIm) -le 4.0 -and $iter -lt $MaxIter) {
                $nextRe = ($zRe * $zRe) - ($zIm * $zIm) + $cRe
                $zIm    = (2.0 * $zRe * $zIm) + $cIm
                $zRe    = $nextRe
                $iter++
            }

            $dist  = [Math]::Sqrt(($nx * $nx * 1.4) + ($ny * $ny))
            $angle = [Math]::Atan2($ny, $nx)
            $angDiff = [Math]::Abs([Math]::Atan2([Math]::Sin($angle - $radarAngle), [Math]::Cos($angle - $radarAngle)))

            $onRing  = ([Math]::Abs($dist - $radarRadius) -lt 0.075)
            $onSweep = ($angDiff -lt 0.14 -and $dist -le 1.15)

            if ($onRing -and $iter -lt $MaxIter) {
                $ch = "@"
            }
            elseif ($onSweep -and $iter -lt $MaxIter) {
                $ch = "~"
            }
            elseif ($iter -eq $MaxIter) {
                $ch = "#"
            }
            else {
                $idx = [int][Math]::Floor(($iter / $MaxIter) * ($Chars.Length - 1))
                $ch = $Chars[$idx]
            }
            [void]$sb.Append($ch)
        }
        $lines.Add($sb.ToString())
    }

    $artStr = $lines -join "`n"
    $fHash  = "0x" + (Get-Sha256Hex "$f`:$arcSec`:$artStr")
    $FrameRoots.Add($fHash)

    $FrameObjects.Add([ordered]@{
        frame_index = $f
        arcsec      = $arcSec
        radar_r     = [Math]::Round($radarRadius, 4)
        frame_root  = $fHash
        ascii_art   = $artStr
    })
}

$MotionManifoldRoot = "0x" + (Get-MerkleRoot -Leaves $FrameRoots.ToArray())
$NftMasterSeal      = "0x" + (Get-MerkleRoot -Leaves @(
    ($AnchorSeal -replace "^0x", ""),
    ($MotionManifoldRoot -replace "^0x", "")
))

Clear-Host
for ($loop = 0; $loop -lt 2; $loop++) {
    foreach ($fr in $FrameObjects) {
        [Console]::SetCursorPosition(0, 0)
        $screen = New-Object System.Text.StringBuilder
        [void]$screen.AppendLine("+================================================================================+")
        [void]$screen.AppendLine(("| MANDELBROT x ZHA MOTION-SENSOR RADAR NFT :: FRAME {0:D2}/{1:D2} | {2,7} arcsec      |" -f ($fr.frame_index + 1), $Frames, $fr.arcsec))
        [void]$screen.AppendLine("+--------------------------------------------------------------------------------+")
        foreach ($ln in ($fr.ascii_art -split "`n")) {
            [void]$screen.AppendLine(("|{0}|" -f $ln))
        }
        [void]$screen.AppendLine("+--------------------------------------------------------------------------------+")
        [void]$screen.AppendLine(("| MOTION MANIFOLD ROOT : {0}  |" -f $MotionManifoldRoot))
        [void]$screen.AppendLine(("| NFT MASTER SEAL      : {0}  |" -f $NftMasterSeal))
        [void]$screen.AppendLine("+================================================================================+")

        Write-Host $screen.ToString() -ForegroundColor Cyan -NoNewline
        Start-Sleep -Milliseconds $DelayMs
    }
}

Write-Host "`n`n[+] MANDELBROT MOTION-SENSOR NFT SEAL LOCKED: $NftMasterSeal" -ForegroundColor Green

$NftPayload = [ordered]@{
    name                 = "Mandelbrot x ZHA Motion-Sensor Radar Brut Seal #001"
    region               = "Southern Hemisphere (Parramatta / Sydney NSW AEDT)"
    frames_count         = $Frames
    motion_manifold_root = $MotionManifoldRoot
    prior_anchor_seal    = $AnchorSeal
    nft_master_seal      = $NftMasterSeal
    frames               = $FrameObjects.ToArray()
}

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($OutNftJson, (($NftPayload | ConvertTo-Json -Depth 6) -replace "`r`n", "`n"), $Utf8NoBom)
Write-Host "[+] Exported Motion-Sensor NFT JSON -> $OutNftJson" -ForegroundColor Green
