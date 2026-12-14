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
    [string]$WorkspacePath = "",
    [int]$RefreshMs = 60
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($WorkspacePath) -or -not (Test-Path -LiteralPath $WorkspacePath)) {
    $WorkspacePath = (Get-Location).Path
}

$MintDir = Join-Path $WorkspacePath "genesis_mints"
if (-not (Test-Path -LiteralPath $MintDir)) {
    New-Item -ItemType Directory -Path $MintDir -Force | Out-Null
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
    if ([string]::IsNullOrEmpty($InputText)) { $InputText = "GENESIS" }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($InputText)
        $hash = $sha.ComputeHash($bytes)
        return ([System.BitConverter]::ToString($hash)).Replace("-", "").ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
}

function Get-MerkleRootAndProof {
    param(
        [string[]]$Leaves,
        [int]$TargetIndex = 0
    )
    if ($null -eq $Leaves -or $Leaves.Count -eq 0) {
        return @{ Root = ("0" * 64); Proof = @() }
    }

    $level = $Leaves
    $idx = $TargetIndex
    $proof = New-Object 'System.Collections.Generic.List[hashtable]'

    while ($level.Count -gt 1) {
        $nextLevel = New-Object 'System.Collections.Generic.List[string]'
        for ($i = 0; $i -lt $level.Count; $i += 2) {
            $left = $level[$i]
            $hasRight = ($i + 1) -lt $level.Count
            $right = if ($hasRight) { $level[$i + 1] } else { $left }

            if ($i -eq $idx) {
                $proof.Add(@{ position = "right"; hash = $right })
                $idx = [int][Math]::Floor($i / 2)
            } elseif (($i + 1) -eq $idx) {
                $proof.Add(@{ position = "left"; hash = $left })
                $idx = [int][Math]::Floor($i / 2)
            }

            $nextLevel.Add((Get-Sha256Hex -InputText "$left$right"))
        }
        $level = $nextLevel.ToArray()
    }

    return @{
        Root  = $level[0]
        Proof = $proof.ToArray()
    }
}

function Get-SelfSufficientWorkspaceState {
    param([string]$Dir)
    $items = @(Get-ChildItem -LiteralPath $Dir -File -ErrorAction SilentlyContinue | Sort-Object Name)
    if ($items.Count -eq 0) {
        $fallbackHash = Get-Sha256Hex -InputText "GENESIS-SEED-$Dir"
        return @{
            Names      = @("genesis_seed.dat")
            Hashes     = @($fallbackHash)
            MerkleRoot = $fallbackHash
            Proof      = @()
        }
    }

    $names = New-Object 'System.Collections.Generic.List[string]'
    $hashes = New-Object 'System.Collections.Generic.List[string]'

    foreach ($f in $items) {
        $names.Add($f.Name)
        $fh = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
        $hashes.Add($fh)
    }

    $merkle = Get-MerkleRootAndProof -Leaves $hashes.ToArray() -TargetIndex 0
    return @{
        Names      = $names.ToArray()
        Hashes     = $hashes.ToArray()
        MerkleRoot = $merkle.Root
        Proof      = $merkle.Proof
    }
}

$WsState = Get-SelfSufficientWorkspaceState -Dir $WorkspacePath
$GenesisBlockHash = Get-Sha256Hex -InputText "GENESIS-MINT-0|$($WsState.MerkleRoot)|$((Get-Date).ToUniversalTime().ToString('o'))"

$OrigCtrlC = [Console]::TreatControlCAsInput
[Console]::TreatControlCAsInput = $true

$LatestMint = @{
    Tick        = [int64]0
    RotationDeg = 0.0
    CenterX     = -0.7436
    CenterY     = 0.1318
    Zoom        = 1.25
    MerkleRoot  = $WsState.MerkleRoot
    FrameHash   = ("0" * 64)
    GenesisSeal = $GenesisBlockHash
    Witnesses   = @("000000", "000000", "000000")
    Quorum      = "3/3"
    ActiveFile  = $WsState.Names[0]
    MerkleProof = $WsState.Proof
    AsciiFrame  = @()
}

try {
    $tick = [int64]0
    $angle = 0.0
    $sb = New-Object System.Text.StringBuilder 16384
    $width = 64
    $height = 20
    $xOffsets = New-Object double[] $width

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

        if ($tick % 120 -eq 0) {
            $WsState = Get-SelfSufficientWorkspaceState -Dir $WorkspacePath
            [System.GC]::Collect()
        }

        $rotAngle = $angle * 0.45
        $cosR = [Math]::Cos($rotAngle)
        $sinR = [Math]::Sin($rotAngle)
        $rotDeg = [Math]::Round((($rotAngle * 180.0 / [Math]::PI) % 360.0 + 360.0) % 360.0, 1)

        $zoom = 1.25 + ([Math]::Sin($angle * 0.35) * 0.70)
        $centerX = -0.7436 + ([Math]::Cos($angle * 0.25) * 0.10)
        $centerY = 0.1318 + ([Math]::Sin($angle * 0.25) * 0.10)
        $maxIter = 26

        $invScaleX = 1.0 / ($width * 0.34 * $zoom)
        $invScaleY = 1.0 / ($height * 0.48 * $zoom)
        $halfW = $width / 2.0
        $halfH = $height / 2.0

        for ($px = 0; $px -lt $width; $px++) {
            $xOffsets[$px] = ($px - $halfW) * $invScaleX
        }

        $plainLines = New-Object string[] $height
        $coloredLines = New-Object string[] $height

        for ($py = 0; $py -lt $height; $py++) {
            $rowChars = New-Object char[] $width
            $dy = ($py - $halfH) * $invScaleY

            for ($px = 0; $px -lt $width; $px++) {
                $dx = $xOffsets[$px]
                $x0 = $centerX + ($dx * $cosR - $dy * $sinR)
                $y0 = $centerY + ($dx * $sinR + $dy * $cosR)

                $x = 0.0
                $y = 0.0
                $iter = 0

                while (($x * $x + $y * $y -le 4.0) -and ($iter -lt $maxIter)) {
                    $xtemp = $x * $x - $y * $y + $x0
                    $y = 2.0 * $x * $y + $y0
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
            $coloredLines[$py] = "$Esc[38;5;240m|$ResetAnsi$Esc[38;5;${colorCode}m$lineStr$ResetAnsi$Esc[38;5;240m|$ResetAnsi"
        }

        $frameHash = Get-Sha256Hex -InputText ($plainLines -join "`n")
        $mRoot = $WsState.MerkleRoot

        $wAlpha = (Get-Sha256Hex -InputText "TRINITY-ALPHA|$GenesisBlockHash|$mRoot|$frameHash").Substring(0, 8)
        $wBeta  = (Get-Sha256Hex -InputText "TRINITY-BETA|$GenesisBlockHash|$mRoot|$frameHash").Substring(0, 8)
        $gammaSync = ($tick % 31) -ne 0
        $wGamma = if ($gammaSync) { (Get-Sha256Hex -InputText "TRINITY-GAMMA|$GenesisBlockHash|$mRoot|$frameHash").Substring(0, 8) } else { "SYNCING." }
        $quorumStr = if ($gammaSync) { "3/3 QUORUM" } else { "2/3 QUORUM" }

        $genesisSeal = Get-Sha256Hex -InputText "GENESIS-MINT|ROOT:$mRoot|FRAME:$frameHash|ROT:$rotDeg|W:$wAlpha-$wBeta-$wGamma"

        $fileIdx = [int]($tick % $WsState.Names.Count)
        $activeFile = $WsState.Names[$fileIdx]
        $activeFileHash = $WsState.Hashes[$fileIdx].Substring(0, 16)

        $LatestMint.Tick        = $tick
        $LatestMint.RotationDeg = $rotDeg
        $LatestMint.CenterX     = $centerX
        $LatestMint.CenterY     = $centerY
        $LatestMint.Zoom        = $zoom
        $LatestMint.MerkleRoot  = $mRoot
        $LatestMint.FrameHash   = $frameHash
        $LatestMint.GenesisSeal = $genesisSeal
        $LatestMint.Witnesses   = @($wAlpha, $wBeta, $wGamma)
        $LatestMint.Quorum      = $quorumStr
        $LatestMint.ActiveFile  = $activeFile
        $LatestMint.MerkleProof = $WsState.Proof
        $LatestMint.AsciiFrame  = $plainLines

        [void]$sb.Clear()
        [void]$sb.Append("$Esc[H")
        [void]$sb.AppendLine("$Esc[38;5;51m=== Z = Z^2 + C ROTATIONAL GENESIS MINT & TRINITY WITNESS (Ctrl+C to Seal) ===$ResetAnsi")
        [void]$sb.AppendLine(("$Esc[38;5;226mOrbit  : ({0:F4}, {1:F4}i) | Zoom: {2:F2}x | Rot: {3,5:F1} deg | Frame: #{4}$ResetAnsi" -f $centerX, $centerY, $zoom, $rotDeg, $tick))
        [void]$sb.AppendLine("$Esc[38;5;231mMerkle Root  : $mRoot$ResetAnsi")
        [void]$sb.AppendLine("$Esc[38;5;201mGenesis Seal : $genesisSeal$ResetAnsi")
        [void]$sb.AppendLine(("$Esc[38;5;46mTrinity Node : {0} [A:{1} | B:{2} | G:{3}]$ResetAnsi" -f $quorumStr, $wAlpha, $wBeta, $wGamma))
        [void]$sb.AppendLine("$Esc[38;5;240m+" + ("-" * $width) + "+$ResetAnsi")

        for ($py = 0; $py -lt $height; $py++) {
            [void]$sb.AppendLine($coloredLines[$py])
        }

        [void]$sb.AppendLine("$Esc[38;5;240m+" + ("-" * $width) + "+$ResetAnsi")
        [void]$sb.AppendLine(("$Esc[38;5;46mMerkle Leaf  : {0,-38} [sha256:{1}...]$ResetAnsi" -f $activeFile, $activeFileHash))

        [Console]::Write($sb.ToString())

        $angle += 0.06
        Start-Sleep -Milliseconds $RefreshMs
    }
} finally {
    [Console]::TreatControlCAsInput = $OrigCtrlC
    try { $Host.UI.RawUI.CursorSize = 25 } catch { }

    $utcNow = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    $sealShort = $LatestMint.GenesisSeal.Substring(0, 12)
    $mintFile = Join-Path $MintDir "MANDELBROT_GENESIS_MINT_$sealShort.json"

    $mintPayload = [ordered]@{

standard               = "MANDELBROT-TRINITY-GENESIS-MINT-PS51-v1"
minted_at_utc          = $utcNow
genesis_block          = $GenesisBlockHash
genesis_seal           = $LatestMint.GenesisSeal
merkle_root            = $LatestMint.MerkleRoot
frame_sha256           = $LatestMint.FrameHash
fractal_state          = [ordered]@{
formula      = "z = z^2 + c (2D Rotational Orbit)"
center_real  = [Math]::Round($LatestMint.CenterX, 6)
center_imag  = [Math]::Round($LatestMint.CenterY, 6)
zoom         = [Math]::Round($LatestMint.Zoom, 4)
rotation_deg = $LatestMint.RotationDeg
frame_number = $LatestMint.Tick
}
trinity_witness        = [ordered]@{
quorum        = $LatestMint.Quorum
witness_alpha = $LatestMint.Witnesses[0]
witness_beta  = $LatestMint.Witnesses[1]
witness_gamma = $LatestMint.Witnesses[2]
}
merkle_inclusion_proof = [ordered]@{
leaf_file  = $WsState.Names[0]
leaf_hash  = $WsState.Hashes[0]
audit_path = $LatestMint.MerkleProof
}
ascii_fractal_art      = $LatestMint.AsciiFrame
}
$mintPayload | ConvertTo-Json -Depth 6 | Set-Content -Path $mintFile -Encoding UTF8
Write-Host "`n==========================================================================" -ForegroundColor Cyan
Write-Host "  MANDELBROT ROTATIONAL GENESIS MINT SEALED (Clean Ctrl+C Exit)" -ForegroundColor Green
Write-Host "  Saved Script   : $PSCommandPath" -ForegroundColor Gray
Write-Host "  Rotation Angle : $($LatestMint.RotationDeg) deg | Zoom: $([Math]::Round($LatestMint.Zoom, 2))x" -ForegroundColor Yellow
Write-Host "  Merkle Root    : $($LatestMint.MerkleRoot)" -ForegroundColor White
Write-Host "  Genesis Seal   : $($LatestMint.GenesisSeal)" -ForegroundColor Magenta
Write-Host "  Mint Artifact  : $mintFile" -ForegroundColor Cyan
Write-Host "==========================================================================" -ForegroundColor Cyan
}

