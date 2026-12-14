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
    [string]$BaseSeed     = "0e0a311f57c8f26550642e9c70affc7da42f4572c8bce64e1353f556bed88011",
    [string]$Chon72Root   = "e9463c075fda528568b85564abf32ca56f5ef08c21f67e345f71c2a758d0799c",
    [string]$AlignedSeal  = "a730caad0b3b0e17306cb8c65758f916e8019933b9f0d8f5abece88fe81c8b56",
    [string]$OutStateJson = "C:\Users\xyoai\BioMerkleOracle\EvmStateProof.json"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Numerics

$Script:TwoPow256 = [System.Numerics.BigInteger]::Pow([System.Numerics.BigInteger]2, 256)

function ConvertTo-UInt256 {
    param([string]$Hex64)
    $clean = ($Hex64.Trim().ToLowerInvariant() -replace "^0x", "").PadLeft(64, "0")
    return [System.Numerics.BigInteger]::Parse("00" + $clean, [System.Globalization.NumberStyles]::HexNumber)
}

function ConvertTo-Hex256 {
    param([System.Numerics.BigInteger]$Val)
    $modVal = $Val % $Script:TwoPow256
    if ($modVal.Sign -lt 0) { $modVal += $Script:TwoPow256 }
    $hex = $modVal.ToString("x")
    if ($hex.Length -gt 64) { $hex = $hex.Substring($hex.Length - 64) }
    return "0x" + $hex.PadLeft(64, "0")
}

function Get-Sha256Hex {
    param([byte[]]$Data)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        return ([System.BitConverter]::ToString($sha.ComputeHash($Data)) -replace "-", "").ToLowerInvariant()
    }
    finally { $sha.Dispose() }
}

function Get-WordBytes32 {
    param([System.Numerics.BigInteger]$Val)
    $hex = (ConvertTo-Hex256 $Val) -replace "^0x", ""
    $bytes = New-Object byte[] 32
    for ($i = 0; $i -lt 32; $i++) {
        $bytes[$i] = [Convert]::ToByte($hex.Substring($i * 2, 2), 16)
    }
    return ,$bytes
}

$Stack   = New-Object System.Collections.Generic.Stack[System.Numerics.BigInteger]
$Storage = New-Object 'System.Collections.Generic.SortedDictionary[string,string]'
$Memory  = New-Object byte[] 256
$GasUsed = 0

function Invoke-EvmOp {
    param([string]$Op, [string]$ArgHex = "")
    switch ($Op) {
        "PUSH32" {
            $Stack.Push((ConvertTo-UInt256 $ArgHex))
            $Script:GasUsed += 3
        }
        "ADD" {
            $a = $Stack.Pop(); $b = $Stack.Pop()
            $Stack.Push(($a + $b) % $Script:TwoPow256)
            $Script:GasUsed += 3
        }
        "MUL" {
            $a = $Stack.Pop(); $b = $Stack.Pop()
            $Stack.Push(($a * $b) % $Script:TwoPow256)
            $Script:GasUsed += 5
        }
        "XOR" {
            $a = $Stack.Pop(); $b = $Stack.Pop()
            $Stack.Push(($a -bxor $b) % $Script:TwoPow256)
            $Script:GasUsed += 3
        }
        "MSTORE" {
            $offset = [int]$Stack.Pop()
            $val    = $Stack.Pop()
            $wBytes = Get-WordBytes32 $val
            [Buffer]::BlockCopy($wBytes, 0, $Memory, $offset, 32)
            $Script:GasUsed += 3
        }
        "SHA256_PRECOMPILE" {
            $offset = [int]$Stack.Pop()
            $len    = [int]$Stack.Pop()
            $slice  = New-Object byte[] $len
            [Buffer]::BlockCopy($Memory, $offset, $slice, 0, $len)
            $digest = Get-Sha256Hex $slice
            $Stack.Push((ConvertTo-UInt256 $digest))
            $Script:GasUsed += (60 + (12 * [Math]::Ceiling($len / 32.0)))
        }
        "SSTORE" {
            $slot = ConvertTo-Hex256 ($Stack.Pop())
            $val  = ConvertTo-Hex256 ($Stack.Pop())
            $Storage[$slot] = $val
            $Script:GasUsed += 20000
        }
        default { throw "Unknown EVM Opcode: $Op" }
    }
}

Write-Host "[*] Executing True 256-Bit EVM Bytecode Pipeline..." -ForegroundColor Cyan

Invoke-EvmOp "PUSH32" $BaseSeed
Invoke-EvmOp "PUSH32" "00"
Invoke-EvmOp "SSTORE"

Invoke-EvmOp "PUSH32" $Chon72Root
Invoke-EvmOp "PUSH32" "01"
Invoke-EvmOp "SSTORE"

Invoke-EvmOp "PUSH32" $AlignedSeal
Invoke-EvmOp "PUSH32" "02"
Invoke-EvmOp "SSTORE"

Invoke-EvmOp "PUSH32" $Chon72Root
Invoke-EvmOp "PUSH32" "00"
Invoke-EvmOp "MSTORE"

Invoke-EvmOp "PUSH32" $AlignedSeal
Invoke-EvmOp "PUSH32" "20"
Invoke-EvmOp "MSTORE"

Invoke-EvmOp "PUSH32" "40"
Invoke-EvmOp "PUSH32" "00"
Invoke-EvmOp "SHA256_PRECOMPILE"
Invoke-EvmOp "PUSH32" "03"
Invoke-EvmOp "SSTORE"

$SlotLeaves = New-Object System.Collections.Generic.List[string]
foreach ($kv in $Storage.GetEnumerator()) {
    $slotBytes = [System.Text.Encoding]::UTF8.GetBytes("$($kv.Key):$($kv.Value)")
    $SlotLeaves.Add((Get-Sha256Hex $slotBytes))
}

$layer = $SlotLeaves
while ($layer.Count -gt 1) {
    $next = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $layer.Count; $i += 2) {
        $l = $layer[$i]
        $r = if (($i + 1) -lt $layer.Count) { $layer[$i + 1] } else { $l }
        $next.Add((Get-Sha256Hex ([System.Text.Encoding]::UTF8.GetBytes($l + $r))))
    }
    $layer = $next
}
$EvmStorageRoot = "0x" + $layer[0]

Write-Host "╔════════════════════════════════════════════════════════════════════════════╗" -ForegroundColor DarkCyan
Write-Host "║  TRUE 256-BIT EVM STATE EXECUTION :: BIOMERKLEORACLE STORAGE TRIE          ║" -ForegroundColor Cyan
Write-Host "╠════════════════════════════════════════════════════════════════════════════╣" -ForegroundColor DarkCyan
foreach ($kv in $Storage.GetEnumerator()) {
    Write-Host ("║ SLOT {0} => {1} ║" -f $kv.Key.Substring(0, 10), $kv.Value) -ForegroundColor Green
}
Write-Host "╠════════════════════════════════════════════════════════════════════════════╣" -ForegroundColor DarkCyan
Write-Host ("║ EVM GAS CONSUMED   : {0,-53} ║" -f "$GasUsed gas") -ForegroundColor Yellow
Write-Host ("║ EVM STORAGE ROOT   : {0} ║" -f $EvmStorageRoot) -ForegroundColor White
Write-Host "╚════════════════════════════════════════════════════════════════════════════╝" -ForegroundColor DarkCyan

$OutSlots = [ordered]@{}
foreach ($kv in $Storage.GetEnumerator()) { $OutSlots[$kv.Key] = $kv.Value }

$EvmWitness = [ordered]@{
    vm_architecture  = "EVM-256 (System.Numerics.BigInteger mod 2^256)"
    gas_used         = $GasUsed
    evm_storage_root = $EvmStorageRoot
    storage_slots    = $OutSlots
}
$EvmWitness | ConvertTo-Json -Depth 4 | Set-Content -Path $OutStateJson -Encoding UTF8
Write-Host "[+] Exported True EVM State Proof -> $OutStateJson" -ForegroundColor Green

