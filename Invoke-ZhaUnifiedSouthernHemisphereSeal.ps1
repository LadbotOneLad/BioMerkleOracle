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
    [string]$BaseDir = "C:\Users\xyoai",
    [string]$OracleRepo = "C:\Users\xyoai\BioMerkleOracle",
    [switch]$AutoCommit,
    [switch]$AutoPush
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Set-Location -LiteralPath $OracleRepo
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$LF = [string][char]10

function Get-Sha256Hex {
    param([byte[]]$Bytes)
    $Sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        return ([System.BitConverter]::ToString($Sha.ComputeHash($Bytes))).Replace("-", "").ToLower()
    } finally {
        $Sha.Dispose()
    }
}

# 1. Hash Slot 73 (Green-Software-Foundation/awesome-green-software)
$GreenDir = Join-Path $BaseDir "awesome-green-software"
$GreenHead = "UNCLONED"
$GreenRoot = "0x" + ("0" * 64)
if (Test-Path -LiteralPath $GreenDir) {
    $GreenHead = (git -C $GreenDir rev-parse HEAD).Trim()
    $RawObjs = git -C $GreenDir rev-list --objects --all
    $Leaves = @()
    foreach ($Line in $RawObjs) {
        if ($Line -match "^([0-9a-f]{40})(?:\s+(.*))?$") {
            $Leaves += (Get-Sha256Hex -Bytes ([System.Text.Encoding]::UTF8.GetBytes("awesome-green-software|$($Matches[1])|$($Matches[2])")))
        }
    }
    $GreenRoot = "0x" + (Get-Sha256Hex -Bytes ([System.Text.Encoding]::UTF8.GetBytes(($Leaves -join "|"))))
}

# 2. Load Upstream Seals (Chon72 + ZHA-TRON)
$Chon72Seal = "0x0000000000000000000000000000000000000000000000000000000000000000"
if (Test-Path -LiteralPath ".\SOVEREIGN_CHON72_ELUA_ENTITY_MESH.json") {
    $CJson = Get-Content -LiteralPath ".\SOVEREIGN_CHON72_ELUA_ENTITY_MESH.json" -Raw | ConvertFrom-Json
    if ($CJson.PSObject.Properties["chon72_elua_master_seal"]) { $Chon72Seal = $CJson.chon72_elua_master_seal }
}

$ZhaTronSeal = "0x0000000000000000000000000000000000000000000000000000000000000000"
if (Test-Path -LiteralPath ".\ZHA_TRON_GRID_STATE.json") {
    $ZJson = Get-Content -LiteralPath ".\ZHA_TRON_GRID_STATE.json" -Raw | ConvertFrom-Json
    if ($ZJson.PSObject.Properties["zha_tron_unified_seal"]) { $ZhaTronSeal = $ZJson.zha_tron_unified_seal }
}

# 3. Determine Southern Hemisphere Season & Solar Scene (Sydney, NSW)
$NowLocal = Get-Date
$Month = $NowLocal.Month
$Season = if ($Month -in @(12, 1, 2)) { "SUMMER_SOLSTICE_PEAK" } elseif ($Month -in @(3, 4, 5)) { "AUTUMN_EQUINOX" } elseif ($Month -in @(6, 7, 8)) { "WINTER_SOLSTICE" } else { "SPRING_EQUINOX" }

$Hour = $NowLocal.Hour
$SceneName = if ($Hour -ge 22 -or $Hour -lt 6) {
    "SLEEP_MODE_2200_SYDNEY_LOCKDOWN"
} elseif ($Hour -lt 9) {
    "MORNING_ROUTINE_0700_SYDNEY"
} elseif ($Hour -lt 20) {
    "DAYTIME_SOLAR_COOLING_WATCH"
} else {
    "EVENING_SUNSET_2000_TRANSITION"
}

# 4. Multi-Protocol Unified Device Inventory (Zigbee + Chinese IoT Local-Only)
$UnifiedDevices = @(
    [ordered]@{ id = "hue_lct015_living";     brand = "Philips Hue"; protocol = "ZIGBEE_3.0";   control = "LOCAL_COORDINATOR"; state = "OFF" },
    [ordered]@{ id = "tradfri_e1603_motion";  brand = "IKEA Tradfri";protocol = "ZIGBEE_3.0";   control = "LOCAL_COORDINATOR"; state = "ARMED" },
    [ordered]@{ id = "tuya_mirabella_plug1";  brand = "Tuya/Mirabella";protocol = "WIFI_2.4GHZ";control = "LOCAL_TASMOTA_LAN"; state = "STANDBY" },
    [ordered]@{ id = "aqara_gate_sensor1";    brand = "Aqara";       protocol = "ZIGBEE_3.0";   control = "LOCAL_ZHA_DIRECT";  state = "CLOSED" },
    [ordered]@{ id = "xiaomi_ble_hygro1";     brand = "Xiaomi";      protocol = "MQTT_LOCAL";   control = "LOCAL_ESP32_BRIDGE";state = "21.8C_53PCT" },
    [ordered]@{ id = "gree_ac_bedroom";       brand = "Gree";        protocol = "WIFI_2.4GHZ";  control = "LOCAL_UDP_7000";    state = "COOL_22C" },
    [ordered]@{ id = "midea_ac_living";       brand = "Midea";       protocol = "WIFI_2.4GHZ";  control = "LOCAL_ESPHOME_UART";state = "ECO_STANDBY" },
    [ordered]@{ id = "loock_nbiot_frontdoor"; brand = "Loock";       protocol = "NB_IOT";       control = "ENCRYPTED_SIM_M2M"; state = "LOCKED" },
    [ordered]@{ id = "lora_perimeter_node1";  brand = "LoRaWAN";     protocol = "LORAWAN_AU915";control = "LOCAL_GATEWAY_915MHZ";state = "ACTIVE" }
)

$SecurityPolicy = [ordered]@{
    iot_vlan_subnet        = "192.168.30.0/24"
    wan_egress_blocked     = $true
    cloud_apis_disabled    = $true
    zigbee_encryption      = "AES-128-CCM"
    wifi_security          = "WPA3-SAE / WPA2-PSK-AES"
    lorawan_regional_plan  = "AU915 (Australia 915-928 MHz)"
    local_mqtt_broker      = "192.168.30.1:1883"
}

$UnifiedDigest = "0x" + (Get-Sha256Hex -Bytes ([System.Text.Encoding]::UTF8.GetBytes("$Chon72Seal|$ZhaTronSeal|$GreenRoot|$Season|$SceneName|$(($UnifiedDevices | ConvertTo-Json -Compress))")))

$Payload = [ordered]@{
    schema                  = "ZHA_UNIFIED_SOUTHERN_HEMISPHERE_SECURITY_v1.0.0"
    timestamp_local         = $NowLocal.ToString("yyyy-MM-ddTHH:mm:sszzz")
    timestamp_utc           = $NowLocal.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    location_profile        = [ordered]@{
        city                = "Sydney, NSW, Australia"
        hemisphere          = "SOUTHERN"
        season              = $Season
        active_scene        = $SceneName
        lorawan_band        = "AU915"
    }
    slot_73_green_software  = [ordered]@{
        slug                = "Green-Software-Foundation/awesome-green-software"
        head_oid            = $GreenHead
        merkle_root         = $GreenRoot
    }
    network_security_policy = $SecurityPolicy
    unified_devices         = $UnifiedDevices
    upstream_anchors        = [ordered]@{
        chon72_elua_seal    = $Chon72Seal
        zha_tron_seal       = $ZhaTronSeal
    }
    unified_southern_seal   = $UnifiedDigest
}

$OutFile = Join-Path $OracleRepo "ZHA_UNIFIED_SOUTHERN_SECURITY_STATE.json"
$JsonText = ($Payload | ConvertTo-Json -Depth 6) -replace "`r`n", $LF
[System.IO.File]::WriteAllText($OutFile, ($JsonText + $LF), $Utf8NoBom)

Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "|  ZHA UNIFIED (ZIGBEE + CHINESE IoT) :: SOUTHERN HEMISPHERE & SECURITY SEALED   |" -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "| Location & Season   : Sydney, NSW ($Season)"
Write-Host "| Active Scene        : $SceneName ($($NowLocal.ToString('HH:mm')) AEDT)"
Write-Host "| Security Posture    : VLAN 192.168.30.0/24 | WAN Blocked | AU915 LoRaWAN"
Write-Host "| Slot 73 Green Root  : $($GreenRoot.Substring(0,18))... ($($GreenHead.Substring(0, [Math]::Min(12, $GreenHead.Length))))"
Write-Host "| SOUTHERN ZHA SEAL   : $UnifiedDigest"
Write-Host "+================================================================================+" -ForegroundColor Green

if ($AutoCommit) {
    git add ZHA_UNIFIED_SOUTHERN_HEMISPHERE_GUIDE.md Invoke-ZhaUnifiedSouthernHemisphereSeal.ps1 ZHA_UNIFIED_SOUTHERN_SECURITY_STATE.json
    git commit -m "feat(zha-southern-73): bind Chinese IoT local security, AU915 & Slot 73 [$($UnifiedDigest.Substring(0,14))]"
    if ($AutoPush) {
        git push origin main
}
}

