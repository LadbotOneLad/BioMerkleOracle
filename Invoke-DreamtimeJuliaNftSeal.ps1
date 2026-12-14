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
# ==============================================================================
# ROBDOE PTY TLD / AIAGENCY101.XYO - MURRI WATER 5D OCEAN MIRROR JULIA NFT v2.0.0
# Geometry : Complex Julia Set (z -> z^2 + c) x 5D Ocean Swell x Mirror Clarity
# Currents : Murri Water Energy // Ngapuhi & Kurri Songline Spiral Harmonics
# Output   : SHA-256 Sealed ASCII Art + ERC-721 Metadata JSON + Git Witness Push
# ==============================================================================

Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue

function Write-ScrollLine {
    param (
        [string]$Text = "",
        [ConsoleColor]$Color = [ConsoleColor]::White,
        [int]$DelayMs = 14
    )
    $Prev = [Console]::ForegroundColor
    [Console]::ForegroundColor = $Color
    [Console]::WriteLine($Text)
    [Console]::ForegroundColor = $Prev
    if ($DelayMs -gt 0) { Start-Sleep -Milliseconds $DelayMs }
}

function Get-Sha256Hex {
    param ([string]$InputText)
    $Sha = [System.Security.Cryptography.SHA256]::Create()
    $Bytes = $Sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($InputText))
    return ([System.BitConverter]::ToString($Bytes)).Replace("-", "").ToLower()
}

function Invoke-DreamtimeJuliaNftSeal {
    [CmdletBinding()]
    param (
        [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
        [string]$CorporateBody = "RobDoe Pty TLD",
        [int]$Width = 70,
        [int]$Height = 28,
        [int]$MaxIter = 40,
        [switch]$AutoPush,
        [int]$ScrollDelayMs = 14
    )

    Process {
        Clear-Host
        if (Test-Path $RepoPath) { Set-Location $RepoPath }
        $Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")

        Write-ScrollLine "========================================================================" Cyan $ScrollDelayMs
        Write-ScrollLine "  ROBDOE PTY TLD :: MURRI WATER 5D OCEAN MOTION // INTERNAL CLARITY     " Cyan $ScrollDelayMs
        Write-ScrollLine "  JULIA SET SPIRAL MIRROR NFT v2.0.0 // TRINITY DOMAIN SEALED           " White $ScrollDelayMs
        Write-ScrollLine "========================================================================" Cyan $ScrollDelayMs
        Write-ScrollLine " [*] MURRI WATER & OCEAN TIMELOCK : $Timestamp" Gray $ScrollDelayMs

        # 1. Sample 5D Kinetic & Temporal Coordinates (x, y, vx, vy, t)
        Write-ScrollLine "`n[*] Sampling 5D ocean motion sensor vectors (300ms kinetic window)..." Yellow $ScrollDelayMs
        $P1 = [System.Windows.Forms.Cursor]::Position
        $T1 = (Get-Date).Ticks
        Start-Sleep -Milliseconds 300
        $P2 = [System.Windows.Forms.Cursor]::Position
        $T2 = (Get-Date).Ticks

        $Vx = [double]($P2.X - $P1.X)
        $Vy = [double]($P2.Y - $P1.Y)
        $DtSec = [Math]::Max(0.001, ($T2 - $T1) / 10000000.0)
        $KineticMag = [Math]::Sqrt(($Vx * $Vx) + ($Vy * $Vy))
        $TemporalPhase = ((Get-Date).Second + ((Get-Date).Millisecond / 1000.0)) * (2.0 * [Math]::PI / 60.0)

        # Complex Julia Seed modulated by 5D Ocean Swell & Murri River Harmonic
        $PhaseOffset = (($Vx * 0.00041) + ($Vy * 0.00033) + ($TemporalPhase * 0.15))
        $C_Re = [Math]::Round(-0.74543 + (0.021 * [Math]::Cos($PhaseOffset * 10.0)), 6)
        $C_Im = [Math]::Round(0.11301 + (0.021 * [Math]::Sin($PhaseOffset * 10.0)), 6)
        $MurriSpiralTwist = [Math]::Round(2.618033 + ($KineticMag * 0.0018), 6)

        Write-ScrollLine ("[+] 5D Vector : Vx={0}, Vy={1}, dT={2:N3}s | c = {3} + {4}i" -f $Vx, $Vy, $DtSec, $C_Re, $C_Im) Green $ScrollDelayMs

        # 2. Compute 5D Ocean Motion + Murri Water Energy + Mirror Clarity Field
        # Water & Crystal ASCII Palette: still water (.), ripples (~), currents (=), crests (* # @)
        $Palette = @(" ", ".", "~", ":", "-", "=", "+", "*", "#", "@")
        $HalfHeight = [int][Math]::Floor($Height / 2)
        $TopHemisphere = @()

        for ($py = 0; $py -lt $HalfHeight; $py++) {
            $RowChars = New-Object System.Text.StringBuilder
            # Normalized vertical coordinate mapped onto upper reflection hemisphere [-1.15 .. -0.04]
            $y0 = -1.15 + (($py / [double]($HalfHeight - 1)) * 1.11)

            for ($px = 0; $px -lt $Width; $px++) {
                $x0 = -1.65 + (($px / [double]($Width - 1)) * 3.30)

                # Polar coordinates for Murri Water Songline Spiral
                $r = [Math]::Sqrt(($x0 * $x0) + ($y0 * $y0))
                $theta = [Math]::Atan2($y0, $x0)

                # 5D Ocean Wave Interference (spatial x,y + kinetic Vx,Vy + temporal phase)
                $OceanSwell5D = [Math]::Sin(($x0 * 3.2) + ($TemporalPhase * 2.0) + ($Vx * 0.02)) *
                                [Math]::Cos(($y0 * 4.5) - ($TemporalPhase * 1.5) + ($Vy * 0.02))

                # Murri Water Energy Logarithmic Spiral Harmonic
                $MurriCurrent = [Math]::Sin(($theta * 4.0) + ([Math]::Log($r + 0.06) * $MurriSpiralTwist * 2.8) + $OceanSwell5D)

                # Complex Julia Set Iteration z = z^2 + c
                $zx = $x0
                $zy = $y0
                $iter = 0
                while ((($zx * $zx) + ($zy * $zy) -le 4.0) -and ($iter -lt $MaxIter)) {
                    $xtemp = ($zx * $zx) - ($zy * $zy) + $C_Re
                    $zy = (2.0 * $zx * $zy) + $C_Im
                    $zx = $xtemp
                    $iter++
                }

                # Fuse Julia interior, Murri water current, and 5D ocean swell
                if ($iter -eq $MaxIter) {
                    if ($MurriCurrent -gt 0.50) {
                        [void]$RowChars.Append("@")
                    } elseif ($MurriCurrent -gt 0.0) {
                        [void]$RowChars.Append("#")
                    } else {
                        [void]$RowChars.Append("*")
                    }
                } else {
                    $Combined = ($iter / [double]$MaxIter) + (0.20 * $MurriCurrent) + (0.12 * $OceanSwell5D)
                    if ($Combined -lt 0.0) { $Combined = 0.0 }
                    if ($Combined -gt 0.99) { $Combined = 0.99 }
                    $Idx = [int][Math]::Floor($Combined * $Palette.Count)
                    [void]$RowChars.Append($Palette[$Idx])
                }
            }
            $TopHemisphere += $RowChars.ToString()
        }

        # 3. Internal Clarity Mirror Horizon + Reflected Lower Ocean Hemisphere
        $MirrorHorizon = ("~" * ([int]($Width / 2) - 9)) + "[ CLARITY MIRROR ]" + ("~" * ($Width - ([int]($Width / 2) + 9)))
        $BottomHemisphere = @()
        for ($i = $TopHemisphere.Count - 1; $i -ge 0; $i--) {
            # Invert wave crests into water ripples on the reflection plane
            $ReflectedLine = $TopHemisphere[$i].Replace("@", "*").Replace("#", "+").Replace("^", "~")
            $BottomHemisphere += $ReflectedLine
        }

        $FullAsciiLines = @()
        $FullAsciiLines += $TopHemisphere
        $FullAsciiLines += $MirrorHorizon
        $FullAsciiLines += $BottomHemisphere

        $TopHash = Get-Sha256Hex -InputText ($TopHemisphere -join "`n")
        $MirrorHash = Get-Sha256Hex -InputText ($BottomHemisphere -join "`n")
        $FullAsciiBlock = ($FullAsciiLines -join "`n")
        $AsciiSha256 = Get-Sha256Hex -InputText $FullAsciiBlock

        # 4. Cross-Link to Trinity Merkle Root (robertdoe.pw | aiagency101.xyo | robdoe.com)
        $TrinityRoot = "0x0248ea5fb99e7fdddc69074ffcbbb1030df90619d1d45ce46a58c2301a130d18"
        if (Test-Path "TRINITY_MERKLE_DAG_WITNESS.json") {
            try {
                $TrinObj = Get-Content "TRINITY_MERKLE_DAG_WITNESS.json" -Raw | ConvertFrom-Json
                if ($TrinObj.Trinity_Merkle_Root) { $TrinityRoot = $TrinObj.Trinity_Merkle_Root }
            } catch { }
        }

        $MasterNftSeal = Get-Sha256Hex -InputText ("$AsciiSha256|$TopHash|$MirrorHash|$TrinityRoot|$CorporateBody")

        # 5. Scroll Chromatic Ocean & Mirror ASCII Frame
        Write-ScrollLine "" White 0
        Write-ScrollLine "+-- [MURRI WATER 5D OCEAN MOTION // INTERNAL CLARITY MIRROR NFT] -------+" Cyan $ScrollDelayMs
        for ($i = 0; $i -lt $FullAsciiLines.Count; $i++) {
            $Line = $FullAsciiLines[$i]
            if ($Line -match "CLARITY MIRROR") {
                Write-ScrollLine ("| " + $Line + " |") White 12
            } elseif ($i -lt $HalfHeight) {
                $C = if ($i % 2 -eq 0) { [ConsoleColor]::Cyan } else { [ConsoleColor]::Green }
                Write-ScrollLine ("| " + $Line + " |") $C 6
            } else {
                $C = if ($i % 2 -eq 0) { [ConsoleColor]::DarkCyan } else { [ConsoleColor]::Blue }
                Write-ScrollLine ("| " + $Line + " |") $C 6
            }
        }
        Write-ScrollLine "+------------------------------------------------------------------------+" Cyan $ScrollDelayMs
        Write-ScrollLine "| [+] JULIA COMPLEX SEED     : c = $C_Re + ${C_Im}i | Murri Spiral: $MurriSpiralTwist" White $ScrollDelayMs
        Write-ScrollLine "| [+] UPPER HEMISPHERE HASH  : 0x$TopHash" DarkCyan $ScrollDelayMs
        Write-ScrollLine "| [+] MIRROR REFLECTION HASH : 0x$MirrorHash" Blue $ScrollDelayMs
        Write-ScrollLine "| [+] TRINITY DOMAIN ROOT    : $TrinityRoot" Gray $ScrollDelayMs
        Write-ScrollLine "| [+] MASTER 5D NFT SEAL     : 0x$MasterNftSeal" Green $ScrollDelayMs
        Write-ScrollLine "+------------------------------------------------------------------------+" Cyan $ScrollDelayMs

        # 6. Export ERC-721 / OpenSea Compliant NFT Metadata JSON
        $NftMetadata = [ordered]@{
            "name"                   = "RobDoe Murri Water 5D Ocean Mirror Julia #002"
            "description"            = "5D motion-sensor seeded Julia Set & Murri Water Songline Spiral ASCII NFT with Internal Clarity Mirror reflection, anchored to RobDoe Pty TLD (robertdoe.pw, aiagency101.xyo, robdoe.com)."

"external_url"           = "robdoe.com"
"timestamp"              = $Timestamp
"entity"                 = $CorporateBody
"ascii_sha256"           = "0x$AsciiSha256"
"upper_hemisphere_sha256"= "0x$TopHash"
"mirror_clarity_sha256"  = "0x$MirrorHash"
"trinity_root"           = $TrinityRoot
"master_nft_seal"        = "0x$MasterNftSeal"
"attributes"             = @(
[ordered]@{ "trait_type" = "Water Harmonic";         "value" = "Murri Water Energy" },
[ordered]@{ "trait_type" = "Dimensionality";         "value" = "5D Ocean Motion Tensor" },
[ordered]@{ "trait_type" = "Symmetry";               "value" = "Internal Clarity Mirror" },
[ordered]@{ "trait_type" = "Julia Real (c_re)";      "value" = $C_Re },
[ordered]@{ "trait_type" = "Julia Imaginary (c_im)"; "value" = $C_Im },
[ordered]@{ "trait_type" = "Murri Spiral Twist";     "value" = $MurriSpiralTwist },
[ordered]@{ "trait_type" = "5D Kinetic Vector";      "value" = "$Vx,$Vy" }
)
"ascii_art_lines"        = $FullAsciiLines
}
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$NftJsonPath = Join-Path $PWD "DREAMTIME_JULIA_ASCII_NFT.json"
[System.IO.File]::WriteAllText($NftJsonPath, ($NftMetadata | ConvertTo-Json -Depth 5), $Utf8NoBom)
Write-ScrollLine "`n[+] 5D Murri Water Mirror NFT Metadata Sealed : $NftJsonPath" Green $ScrollDelayMs
# 7. Clean Git Stage, Commit & Push
if ($AutoPush) {
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
$env:Path += ";C:\Program Files\Git\cmd"
}
Write-ScrollLine "[*] Pushing Murri Water 5D Ocean Mirror NFT Seal to origin main..." Yellow $ScrollDelayMs
git add Invoke-DreamtimeJuliaNftSeal.ps1 DREAMTIME_JULIA_ASCII_NFT.json
git commit -m "feat(nft): add Murri Water Energy, 5D Ocean Motion & Internal Clarity Mirror Julia NFT"
git push -u origin main
Write-ScrollLine "[+] Murri Water 5D Ocean Mirror NFT pushed cleanly to origin main." Green $ScrollDelayMs
}
}
}
Invoke-DreamtimeJuliaNftSeal -AutoPush
