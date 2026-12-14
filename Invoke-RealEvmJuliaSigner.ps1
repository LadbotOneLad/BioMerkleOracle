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
    [string]$RpcUrl = "http://127.0.0.1:8545",
    [int]$RefreshMs = 70
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "SilentlyContinue"

if ([string]::IsNullOrWhiteSpace($BaseDir) -or -not (Test-Path -LiteralPath $BaseDir)) {
    $BaseDir = (Get-Location).Path
}

$OutDir = Join-Path $BaseDir "signed_julia_states"
if (-not (Test-Path -LiteralPath $OutDir)) {
    New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
}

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

# 1. Real Windows CNG ECDSA (P-256) Validator Keypair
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

# 2. Real Local EVM JSON-RPC Query Helper
function Get-LocalEvmRpcState {
    param([string]$Url)
    try {
        $body = '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}'
        $resp = Invoke-RestMethod -Uri $Url -Method Post -Body $body -ContentType "application/json" -TimeoutSec 1
        if ($null -ne $resp.result) {
            $blk = [Convert]::ToInt64($resp.result, 16)
            return @{ Online = $true; Block = $blk; Raw = $resp.result }
        }
    } catch { }
    return @{ Online = $false; Block = 0; Raw = "0x0" }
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

$OrigCtrlC = [Console]::TreatControlCAsInput
[Console]::TreatControlCAsInput = $true

$Latest = @{
    Tick       = [int64]0
    Cr         = 0.0
    Ci         = 0.0
    StateRoot  = ("0" * 64)
    Signature  = ""
    Verified   = $false
    EvmState   = @{ Online = $false; Block = 0; Raw = "0x0" }
    AsciiFrame = @()
}

try {
    $tick = [int64]0
    $theta = 0.0
    $width = 64
    $height = 22
    $sb = New-Object System.Text.StringBuilder 16384
    $evmState = Get-LocalEvmRpcState -Url $RpcUrl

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
        if ($tick % 25 -eq 0) {
            $evmState = Get-LocalEvmRpcState -Url $RpcUrl
        }

        # Julia Set Parameter c = 0.7885 * e^(i * theta)
        $cr = 0.7885 * [Math]::Cos($theta)
        $ci = 0.7885 * [Math]::Sin($theta)
        $maxIter = 28

        $plainLines = New-Object string[] $height
        $coloredLines = New-Object string[] $height

        for ($py = 0; $py -lt $height; $py++) {
            $rowChars = New-Object char[] $width
            $zy0 = ($py - ($height / 2.0)) / ($height * 0.42)

            for ($px = 0; $px -lt $width; $px++) {
                $zx = ($px - ($width / 2.0)) / ($width * 0.30)
                $zy = $zy0
                $iter = 0

                while (($zx * $zx + $zy * $zy -le 4.0) -and ($iter -lt $maxIter)) {
                    $tmp = $zx * $zx - $zy * $zy + $cr
                    $zy = 2.0 * $zx * $zy + $ci
                    $zx = $tmp
                    $iter++
                }

                $rowChars[$px] = if ($iter -eq $maxIter) { ' ' } else { $Glyphs[($iter + $tick) % $Glyphs.Length] }
            }

            $lineStr = -join $rowChars
            $plainLines[$py] = $lineStr
            $col = $Palette[($py + $tick) % $Palette.Count]
            $coloredLines[$py] = "$Esc[38;5;240m|$ResetAnsi$Esc[38;5;${col}m$lineStr$ResetAnsi$Esc[38;5;240m|$ResetAnsi"
        }

        # Compute State Root & Sign with Real ECDSA Private Key
        $frameDigest = Get-Sha256Hex -Text ($plainLines -join "`n")
        $stateRoot = Get-Sha256Hex -Text "JULIA-EVM-STATE|ADDR:$ValidatorAddr|BLK:$($evmState.Block)|TICK:$tick|FRAME:$frameDigest"
        $payloadBytes = [System.Text.Encoding]::UTF8.GetBytes($stateRoot)
        $sigBytes = $Ecdsa.SignData($payloadBytes)
        $isValid = $Ecdsa.VerifyData($payloadBytes, $sigBytes)
        $sigHex = ([System.BitConverter]::ToString($sigBytes)).Replace("-", "").ToLowerInvariant()

        $Latest.Tick       = $tick
        $Latest.Cr         = [Math]::Round($cr, 6)
        $Latest.Ci         = [Math]::Round($ci, 6)
        $Latest.StateRoot  = $stateRoot
        $Latest.Signature  = $sigHex
        $Latest.Verified   = $isValid
        $Latest.EvmState   = $evmState
        $Latest.AsciiFrame = $plainLines

        $evmLabel = if ($evmState.Online) { "ONLINE (Block #$($evmState.Block))" } else { "OFFLINE ($RpcUrl)" }
        $evmCol = if ($evmState.Online) { "$Esc[38;5;46m" } else { "$Esc[38;5;214m" }

        [void]$sb.Clear()
        [void]$sb.Append("$Esc[H")
        [void]$sb.AppendLine("$Esc[38;5;51m=== JULIA SET (Z = Z^2 + C) + REAL ECDSA SIGNER & EVM RPC (Ctrl+C) ===$ResetAnsi")
        [void]$sb.AppendLine(("$Esc[38;5;226mValidator Addr : {0} | ECDSA Verified: {1} | Frame #{2}$ResetAnsi" -f $ValidatorAddr, $isValid, $tick))
        [void]$sb.AppendLine(("{0}Local EVM RPC  : {1} | Julia c = {2,8:F5} + {3,8:F5}i$ResetAnsi" -f $evmCol, $evmLabel, $cr, $ci))
        [void]$sb.AppendLine("$Esc[38;5;46mState RootHash : $stateRoot$ResetAnsi")
        [void]$sb.AppendLine("$Esc[38;5;201mECDSA Sig (r|s): $($sigHex.Substring(0,64))...$ResetAnsi")
        [void]$sb.AppendLine("$Esc[38;5;240m+" + ("-" * $width) + "+$ResetAnsi")

        for ($py = 0; $py -lt $height; $py++) {
            [void]$sb.AppendLine($coloredLines[$py])
        }

        [void]$sb.AppendLine("$Esc[38;5;240m+" + ("-" * $width) + "+$ResetAnsi")
        [Console]::Write($sb.ToString())

        $theta += 0.055
        Start-Sleep -Milliseconds $RefreshMs
    }
} finally {
    [Console]::TreatControlCAsInput = $OrigCtrlC
    try { $Host.UI.RawUI.CursorSize = 25 } catch { }

    $stamp = (Get-Date).ToUniversalTime().ToString("yyyyMMdd_HHmmssZ")
    $outFile = Join-Path $OutDir "SIGNED_JULIA_EVM_STATE_$stamp.json"

    $receipt = [ordered]@{
        standard          = "JULIA-ECDSA-EVM-STATE-RECEIPT-PS51-v1"
        signed_at_utc     = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
        validator_address = $ValidatorAddr
        ecdsa_curve       = "NIST-P256-SHA256"
        signature_valid   = $Latest.Verified
        state_roothash    = $Latest.StateRoot
        ecdsa_signature   = $Latest.Signature
        evm_rpc_endpoint  = $RpcUrl
        evm_rpc_online    = $Latest.EvmState.Online
        evm_block_number  = $Latest.EvmState.Block
        julia_parameters  = [ordered]@{
            c_real = $Latest.Cr
            c_imag = $Latest.Ci
            frame  = $Latest.Tick
        }
        ascii_julia_art   = $Latest.AsciiFrame
    }

    $receipt | ConvertTo-Json -Depth 4 | Set-Content -Path $outFile -Encoding UTF8
    $Ecdsa.Dispose()

    Write-Host "`n==========================================================================" -ForegroundColor Cyan
    Write-Host "  CRYPTOGRAPHICALLY SIGNED JULIA STATE EXPORTED (Ctrl+C Clean Exit)" -ForegroundColor Green
    Write-Host "  Validator Addr  : $ValidatorAddr" -ForegroundColor Yellow
    Write-Host "  State RootHash  : $($Latest.StateRoot)" -ForegroundColor White
    Write-Host "  ECDSA Verified  : $($Latest.Verified)" -ForegroundColor Magenta
    Write-Host "  Saved Receipt   : $outFile" -ForegroundColor Cyan
    Write-Host "==========================================================================" -ForegroundColor Cyan
}

