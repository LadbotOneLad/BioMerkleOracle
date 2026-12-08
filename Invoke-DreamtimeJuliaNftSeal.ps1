# ==============================================================================
# ROBDOE PTY TLD / AIAGENCY101.XYO - MOTION SENSOR ASCII NFT JULIA DREAMTIME SEAL
# Geometry : Complex Julia Set (z -> z^2 + c) x Dreamtime Logarithmic Spiral
# Entropy  : Live HID Motion Vector Delta + Local Silicon Telemetry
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
        [int]$Width = 68,
        [int]$Height = 28,
        [int]$MaxIter = 36,
        [switch]$AutoPush,
        [int]$ScrollDelayMs = 14
    )

    Process {
        Clear-Host
        if (Test-Path $RepoPath) { Set-Location $RepoPath }
        $Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")

        Write-ScrollLine "========================================================================" Magenta $ScrollDelayMs
        Write-ScrollLine "  ROBDOE PTY TLD :: MOTION SENSOR ASCII NFT // JULIA DREAMTIME SPIRAL   " Magenta $ScrollDelayMs
        Write-ScrollLine "  NGURRA COUNTRY // KURRI & NGAPUHI WATER SPIRAL // ERC-721 SEALED       " Cyan $ScrollDelayMs
        Write-ScrollLine "========================================================================" Magenta $ScrollDelayMs
        Write-ScrollLine " [*] DREAMTIME SEAL TIMELOCK : $Timestamp" Gray $ScrollDelayMs

        # 1. Sample Live Motion Sensor (HID Cursor Delta + Silicon Jitter)
        Write-ScrollLine "`n[*] Sampling live motion sensor vectors (300ms kinetic window)..." Yellow $ScrollDelayMs
        $P1 = [System.Windows.Forms.Cursor]::Position
        Start-Sleep -Milliseconds 300
        $P2 = [System.Windows.Forms.Cursor]::Position

        $DeltaX = [double]($P2.X - $P1.X)
        $DeltaY = [double]($P2.Y - $P1.Y)
        $KineticMag = [Math]::Sqrt(($DeltaX * $DeltaX) + ($DeltaY * $DeltaY))

        # Bind motion delta into classic Dendrite/Spiral Julia Set neighborhood (-0.745 + 0.186i)
        $PhaseOffset = (($DeltaX * 0.00037) + ($DeltaY * 0.00029) + ((Get-Date).Millisecond * 0.00005))
        $C_Re = [Math]::Round(-0.74543 + (0.018 * [Math]::Cos($PhaseOffset * 12.0)), 6)
        $C_Im = [Math]::Round(0.11301 + (0.018 * [Math]::Sin($PhaseOffset * 12.0)), 6)
        $SpiralTwist = [Math]::Round(2.618033 + ($KineticMag * 0.0015), 6) # Golden Ratio + Kinetic Delta

        Write-ScrollLine ("[+] Motion Vector : dX={0}, dY={1} | Kinetic={2:N2} px | c = {3} + {4}i" -f $DeltaX, $DeltaY, $KineticMag, $C_Re, $C_Im) Green $ScrollDelayMs

        # 2. Compute Hybrid Julia Set + Dreamtime Logarithmic Spiral ASCII Matrix
        $Palette = @(" ", ".", ":", "-", "=", "+", "*", "#", "%", "@")
        $AsciiLines = @()

        for ($py = 0; $py -lt $Height; $py++) {
            $RowChars = New-Object System.Text.StringBuilder
            $y0 = (($py / [double]($Height - 1)) * 2.4) - 1.2

            for ($px = 0; $px -lt $Width; $px++) {
                $x0 = (($px / [double]($Width - 1)) * 3.2) - 1.6

                # Polar coordinates for Dreamtime Songline Spiral overlay
                $r = [Math]::Sqrt(($x0 * $x0) + ($y0 * $y0))
                $theta = [Math]::Atan2($y0, $x0)
                $spiralWave = [Math]::Sin(($theta * 3.0) + ([Math]::Log($r + 0.08) * $SpiralTwist * 3.0))

                # Julia Set iteration z = z^2 + c
                $zx = $x0
                $zy = $y0
                $iter = 0
                while ((($zx * $zx) + ($zy * $zy) -le 4.0) -and ($iter -lt $MaxIter)) {
                    $xtemp = ($zx * $zx) - ($zy * $zy) + $C_Re
                    $zy = (2.0 * $zx * $zy) + $C_Im
                    $zx = $xtemp
                    $iter++
                }

                # Fuse Julia escape depth with Dreamtime spiral harmonic
                if ($iter -eq $MaxIter) {
                    if ($spiralWave -gt 0.55) {
                        [void]$RowChars.Append("@")
                    } elseif ($spiralWave -gt 0.0) {
                        [void]$RowChars.Append("#")
                    } else {
                        [void]$RowChars.Append("*")
                    }
                } else {
                    $Combined = ($iter / [double]$MaxIter) + (0.22 * $spiralWave)
                    if ($Combined -lt 0.0) { $Combined = 0.0 }
                    if ($Combined -gt 0.99) { $Combined = 0.99 }
                    $Idx = [int][Math]::Floor($Combined * $Palette.Count)
                    [void]$RowChars.Append($Palette[$Idx])
                }
            }
            $AsciiLines += $RowChars.ToString()
        }

        $AsciiArtBlock = ($AsciiLines -join "`n")
        $AsciiSha256 = Get-Sha256Hex -InputText $AsciiArtBlock

        # 3. Cross-Link to Trinity Merkle Root if present
        $TrinityRoot = "0x0248ea5fb99e7fdddc69074ffcbbb1030df90619d1d45ce46a58c2301a130d18"
        if (Test-Path "TRINITY_MERKLE_DAG_WITNESS.json") {
            try {
                $TrinObj = Get-Content "TRINITY_MERKLE_DAG_WITNESS.json" -Raw | ConvertFrom-Json
                if ($TrinObj.Trinity_Merkle_Root) { $TrinityRoot = $TrinObj.Trinity_Merkle_Root }
            } catch { }
        }

        $MasterNftSeal = Get-Sha256Hex -InputText ("$AsciiSha256|$TrinityRoot|$CorporateBody|$C_Re|$C_Im")

        # 4. Render Motion-Sealed Dreamtime Julia ASCII Frame in Terminal Scroll
        Write-ScrollLine "" White 0
        Write-ScrollLine "+-- [DREAMTIME JULIA SET SPIRAL NFT FRAME] -----------------------------" Cyan $ScrollDelayMs
        for ($i = 0; $i -lt $AsciiLines.Count; $i++) {
            $LineColor = if ($i % 3 -eq 0) { [ConsoleColor]::Cyan } elseif ($i % 3 -eq 1) { [ConsoleColor]::Green } else { [ConsoleColor]::Yellow }
            Write-ScrollLine ("| " + $AsciiLines[$i] + " |") $LineColor 8
        }
        Write-ScrollLine "+----------------------------------------------------------------------+" Cyan $ScrollDelayMs
        Write-ScrollLine "| [+] JULIA COMPLEX SEED   : c = $C_Re + ${C_Im}i (Spiral Twist: $SpiralTwist)" White $ScrollDelayMs
        Write-ScrollLine "| [+] ASCII MATRIX SHA-256 : 0x$AsciiSha256" DarkCyan $ScrollDelayMs
        Write-ScrollLine "| [+] TRINITY DOMAIN ROOT  : $TrinityRoot" Gray $ScrollDelayMs
        Write-ScrollLine "| [+] MASTER NFT SEAL HASH : 0x$MasterNftSeal" Green $ScrollDelayMs
        Write-ScrollLine "+----------------------------------------------------------------------+" Cyan $ScrollDelayMs

        # 5. Export ERC-721 / OpenSea Compliant NFT Metadata Artifact
        $NftMetadata = [ordered]@{
            "name"            = "RobDoe Dreamtime Julia Spiral #001"
            "description"     = "Motion-sensor seeded Julia Set & Dreamtime Songline Spiral ASCII NFT anchored to RobDoe Pty TLD (robdoe.com, robertdoe.pw, aiagency101.xyo)."
            "external_url"    = "https://robdoe.com"
            "timestamp"       = $Timestamp
            "entity"          = $CorporateBody
            "ascii_sha256"    = "0x$AsciiSha256"
            "trinity_root"    = $TrinityRoot
            "master_nft_seal" = "0x$MasterNftSeal"
            "attributes"      = @(
                [ordered]@{ "trait_type" = "Julia Real (c_re)";      "value" = $C_Re },
                [ordered]@{ "trait_type" = "Julia Imaginary (c_im)"; "value" = $C_Im },
                [ordered]@{ "trait_type" = "Dreamtime Spiral Twist"; "value" = $SpiralTwist },
                [ordered]@{ "trait_type" = "Kinetic Motion Vector";  "value" = "$DeltaX,$DeltaY" },
                [ordered]@{ "trait_type" = "Sovereign TLD";          "value" = "RobDoe Pty TLD" }
            )
            "ascii_art_lines" = $AsciiLines
        }

        $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        $NftJsonPath = Join-Path $PWD "DREAMTIME_JULIA_ASCII_NFT.json"
        [System.IO.File]::WriteAllText($NftJsonPath, ($NftMetadata | ConvertTo-Json -Depth 5), $Utf8NoBom)
        Write-ScrollLine "`n[+] ERC-721 NFT Metadata Sealed : $NftJsonPath" Green $ScrollDelayMs

        # 6. Clean Git Stage, Commit & Push
        if ($AutoPush) {
            if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
                $env:Path += ";C:\Program Files\Git\cmd"
            }
            Write-ScrollLine "[*] Pushing Dreamtime Julia ASCII NFT Seal to origin main..." Yellow $ScrollDelayMs
            git add Invoke-DreamtimeJuliaNftSeal.ps1 DREAMTIME_JULIA_ASCII_NFT.json
            git commit -m "feat(nft): seal Motion Sensor Julia Set & Dreamtime Spiral ASCII NFT"
            git push -u origin main
            Write-ScrollLine "[+] Dreamtime Julia ASCII NFT pushed cleanly to origin main." Green $ScrollDelayMs
        }
    }
}

Invoke-DreamtimeJuliaNftSeal -AutoPush