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
    [string]$TrinityGenesis = "a730caad0b3b0e17306cb8c65758f916e8019933b9f0d8f5abece88fe81c8b56",
    [double]$AnchorLat      = -33.8150,
    [double]$AnchorLon      = 151.0011,
    [int]$CanvasWidth       = 800,
    [int]$CanvasHeight      = 600,
    [string]$OutWitnessJson = "C:\Users\xyoai\BioMerkleOracle\XYO_17Sat_PixelWitness.json"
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

$SatCatalog = @(
    @("GPS-PRN03","GPS",20200.0,18.4,42.0), @("GPS-PRN14","GPS",20200.0,64.2,115.0), @("GPS-PRN22","GPS",20200.0,51.8,289.0), @("GPS-PRN31","GPS",20200.0,73.5,198.0),
    @("GAL-E04","Galileo",23222.0,47.1,65.0), @("GAL-E11","Galileo",23222.0,81.0,312.0), @("GAL-E19","Galileo",23222.0,34.6,154.0), @("GAL-E27","Galileo",23222.0,62.9,241.0),
    @("GLO-R05","GLONASS",19130.0,39.5,88.0), @("GLO-R12","GLONASS",19130.0,68.4,176.0), @("GLO-R21","GLONASS",19130.0,55.0,330.0),
    @("BDS-C08","BeiDou",21528.0,59.2,14.0), @("BDS-C19","BeiDou",21528.0,76.8,128.0), @("BDS-C33","BeiDou",21528.0,44.3,267.0), @("BDS-C41","BeiDou",21528.0,67.1,349.0),
    @("QZS-J01","QZSS",35786.0,53.6,4.5), @("QZS-J04","QZSS",35786.0,49.2,356.0)
)

$lat0Rad = $AnchorLat * [Math]::PI / 180.0
$detJ = ($CanvasWidth / 360.0) * (-$CanvasHeight / (360.0 * [Math]::Cos($lat0Rad)))

$Entries = New-Object System.Collections.Generic.List[object]
$Leaves  = New-Object System.Collections.Generic.List[string]

for ($i = 0; $i -lt $SatCatalog.Count; $i++) {
    $sv  = $SatCatalog[$i][0]
    $con = $SatCatalog[$i][1]
    $alt = [double]$SatCatalog[$i][2]
    $el  = [double]$SatCatalog[$i][3] * [Math]::PI / 180.0
    $az  = [double]$SatCatalog[$i][4] * [Math]::PI / 180.0

    $psi  = [Math]::Acos((6371.0 / (6371.0 + $alt)) * [Math]::Cos($el)) - $el
    $slat = $AnchorLat + (($psi * [Math]::Cos($az)) * 180.0 / [Math]::PI)
    $slon = $AnchorLon + ((($psi * [Math]::Sin($az)) / [Math]::Cos($lat0Rad)) * 180.0 / [Math]::PI)

    $px = $CanvasWidth * ($slon + 180.0) / 360.0
    $sLatRad = $slat * [Math]::PI / 180.0
    $py = $CanvasHeight * (1.0 - ([Math]::Log([Math]::Tan($sLatRad) + (1.0 / [Math]::Cos($sLatRad))) / [Math]::PI)) / 2.0

    $ax = [int][Math]::Max(0, [Math]::Min(79, [Math]::Floor(($px / $CanvasWidth) * 80.0)))
    $ay = [int][Math]::Max(0, [Math]::Min(29, [Math]::Floor(($py / $CanvasHeight) * 30.0)))

    $bw = "XYO-BW|SV:{0}|Constellation:{1}|Lat:{2:F6}|Lon:{3:F6}|CanvasPx:({4:F4},{5:F4})|AsciiCell:({6},{7})|Seed:{8}" -f $sv, $con, $slat, $slon, $px, $py, $ax, $ay, $TrinityGenesis
    $Leaves.Add($bw)

    $Entries.Add([PSCustomObject]@{
        witness_index          = $i + 1
        satellite_id           = $sv
        constellation          = $con
        sub_lat                = [Math]::Round($slat, 6)
        sub_lon                = [Math]::Round($slon, 6)
        pixel_xy               = @([Math]::Round($px, 4), [Math]::Round($py, 4))
        ascii_80x30_xy         = @($ax, $ay)
        xyo_bound_witness_hash = (Get-Sha256Hex $bw)
    })
}

$r17 = Get-MerkleRoot -Leaves $Leaves.ToArray()
$finalSeal = Get-MerkleRoot -Leaves @($TrinityGenesis, $r17)

Write-Host "+================================================================================+" -ForegroundColor DarkCyan
Write-Host "|  XYO 17-SATELLITE BOUND WITNESS :: SYMPY/NUMPY ANALYTICAL PIXEL ENGINE         |" -ForegroundColor Cyan
Write-Host "+================================================================================+" -ForegroundColor DarkCyan
Write-Host ("| Jacobian det(J) : {0,-60} |" -f $detJ) -ForegroundColor Yellow
Write-Host "+--------------------------------------------------------------------------------+" -ForegroundColor DarkCyan

foreach ($sat in $Entries) {
    $line = "| #{0:D2} {1,-9} ({2,-7}) | Px=({3,7:N2},{4,7:N2}) | Grid=({5:D2},{6:D2}) | BW:{7}... |" -f $sat.witness_index, $sat.satellite_id, $sat.constellation, $sat.pixel_xy[0], $sat.pixel_xy[1], $sat.ascii_80x30_xy[0], $sat.ascii_80x30_xy[1], $sat.xyo_bound_witness_hash.Substring(0, 14)
    Write-Host $line -ForegroundColor Green
}

Write-Host "+--------------------------------------------------------------------------------+" -ForegroundColor DarkCyan
Write-Host ("| XYO 17-SAT MERKLE ROOT   : {0}    |" -f $r17) -ForegroundColor Yellow
Write-Host ("| XYO-TRINITY PIXEL SEAL   : {0}    |" -f $finalSeal) -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor DarkCyan

$OutObj = [ordered]@{
    origin_parramatta_nsw  = @{ lat = $AnchorLat; lon = $AnchorLon }
    jacobian_det           = $detJ
    xyo_17sat_merkle_root  = $r17
    xyo_trinity_pixel_seal = $finalSeal
    satellites             = $Entries.ToArray()
}
[System.IO.File]::WriteAllText($OutWitnessJson, ($OutObj | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($false)))
Write-Host "[+] Saved 17-Satellite XYO Pixel Witness Proof -> $OutWitnessJson" -ForegroundColor Cyan
