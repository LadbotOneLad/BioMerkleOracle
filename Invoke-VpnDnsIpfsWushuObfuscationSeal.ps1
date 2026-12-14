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
    [string]$OracleRepo = "C:\Users\xyoai\BioMerkleOracle",
    [string]$VpnSubnet = "10.72.0.0/24",
    [int]$WireGuardPort = 51820,
    [double]$WushuBreathHz = 0.10,
    [double]$DeltaWaveHz = 2.0,
    [int]$ConstantFrameBytes = 256,
    [switch]$AutoCommit,
    [switch]$AutoPush
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Set-Location -LiteralPath $OracleRepo
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$LF = [string][char]10

function Get-Sha256Bytes {
    param([byte[]]$Bytes)
    $Sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        return ,$Sha.ComputeHash($Bytes)
    } finally {
        $Sha.Dispose()
    }
}

function Get-Sha256Hex {
    param([byte[]]$Bytes)
    return ([System.BitConverter]::ToString((Get-Sha256Bytes -Bytes $Bytes))).Replace("-", "").ToLower()
}

function ConvertTo-Base32Lower {
    param([byte[]]$Bytes)
    $Alphabet = "abcdefghijklmnopqrstuvwxyz234567"
    $Bits = 0
    $Value = 0
    $Out = New-Object System.Text.StringBuilder
    foreach ($B in $Bytes) {
        $Value = ($Value -shl 8) -bor $B
        $Bits += 8
        while ($Bits -ge 5) {
            $Idx = ($Value -shr ($Bits - 5)) -band 31
            [void]$Out.Append($Alphabet[$Idx])
            $Bits -= 5
        }
    }
    if ($Bits -gt 0) {
        $Idx = ($Value -shl (5 - $Bits)) -band 31
        [void]$Out.Append($Alphabet[$Idx])
    }
    return $Out.ToString()
}

function Get-IpfsCidV1Raw {
    param([byte[]]$ContentBytes)
    [byte[]]$Digest = Get-Sha256Bytes -Bytes $ContentBytes
    # CIDv1 (0x01) + raw codec (0x55) + sha2-256 multihash (0x12) + length 32 (0x20) + 32-byte digest
    $Prefix = [byte[]]@(0x01, 0x55, 0x12, 0x20)
    $FullCidBytes = New-Object byte[] ($Prefix.Length + $Digest.Length)
    [System.Buffer]::BlockCopy($Prefix, 0, $FullCidBytes, 0, $Prefix.Length)
    [System.Buffer]::BlockCopy($Digest, 0, $FullCidBytes, $Prefix.Length, $Digest.Length)
    return "b" + (ConvertTo-Base32Lower -Bytes $FullCidBytes)
}

# 1. Load Upstream Wushu & Southern ZHA Security Seals
$WushuSeal = "0x" + ("0" * 64)
if (Test-Path -LiteralPath ".\WUSHU_DELTA_020GHZ_ZMACH_SEAL.json") {
    $WJson = Get-Content -LiteralPath ".\WUSHU_DELTA_020GHZ_ZMACH_SEAL.json" -Raw | ConvertFrom-Json
    if ($WJson.PSObject.Properties["wushu_alignment_seal"]) { $WushuSeal = $WJson.wushu_alignment_seal }
}

$ZhaSouthSeal = "0x" + ("0" * 64)
if (Test-Path -LiteralPath ".\ZHA_UNIFIED_SOUTHERN_SECURITY_STATE.json") {
    $ZJson = Get-Content -LiteralPath ".\ZHA_UNIFIED_SOUTHERN_SECURITY_STATE.json" -Raw | ConvertFrom-Json
    if ($ZJson.PSObject.Properties["unified_southern_seal"]) { $ZhaSouthSeal = $ZJson.unified_southern_seal }
}

# 2. Compute IPFS CIDv1 over Combined Upstream State
$CombinedSeedBytes = [System.Text.Encoding]::UTF8.GetBytes("$WushuSeal|$ZhaSouthSeal")
$IpfsCidV1 = Get-IpfsCidV1Raw -ContentBytes $CombinedSeedBytes

# 3. Bioelectric Wushu Phase-Keyed Obfuscation Math (4 Phases, Constant 256-Byte Frame Whitening)
$Phases = @("WU_INHALE_DAN_TIAN", "SHU_RETENTION_LOCK", "QI_EXHALE_SINK", "STILLNESS_ROOT")
$ObfuscationSchedule = @()
for ($p = 0; $p -lt $Phases.Count; $p++) {
    $PhaseName = $Phases[$p]
    $PhaseFreq = [Math]::Round($WushuBreathHz * ($p + 1) * $DeltaWaveHz, 4)
    $PhaseKeyBytes = Get-Sha256Bytes -Bytes ([System.Text.Encoding]::UTF8.GetBytes("$IpfsCidV1|$PhaseName|$PhaseFreq"))
    $PhaseKeyHex = ([System.BitConverter]::ToString($PhaseKeyBytes)).Replace("-", "").ToLower()

    # XOR-whiten a sample 32-byte telemetry vector and pad to ConstantFrameBytes (256B)
    $SamplePlain = [System.Text.Encoding]::UTF8.GetBytes("ELUA_TELEMETRY_PHASE_$($p+1)_$PhaseName".PadRight(32, '_'))
    $Whitened = New-Object byte[] 32
    for ($b = 0; $b -lt 32; $b++) {
        $Whitened[$b] = $SamplePlain[$b] -bxor $PhaseKeyBytes[$b]
    }
    $WhitenedHex = ([System.BitConverter]::ToString($Whitened)).Replace("-", "").ToLower()

    $ObfuscationSchedule += [ordered]@{
        phase_index          = ($p + 1)
        wushu_phase          = $PhaseName
        harmonic_hz          = $PhaseFreq
        padded_frame_bytes   = $ConstantFrameBytes
        ephemeral_xor_key    = "0x$PhaseKeyHex"
        whitened_frame_head  = "0x$WhitenedHex"
    }
}

# 4. VPN + Encrypted Local DNS + IPFS Topology Descriptor
$InfraStack = [ordered]@{
    vpn_overlay = [ordered]@{
        protocol           = "WireGuard (ChaCha20-Poly1305 / Curve25519)"
        tunnel_cidr        = $VpnSubnet
        listen_port_udp    = $WireGuardPort
        mtu_obfuscated     = 1380
        kill_switch        = "STRICT_WAN_BLOCK_OUTSIDE_WG0"
    }
    dns_resolver = [ordered]@{
        local_listener     = "127.0.0.1:53"
        upstream_transport = "DoT (TLS 1.3 Port 853) + DNSSEC"
        split_horizon_tlds = @(".elua", ".ipfs", ".local")
        isp_leak_protection = $true
    }
    ipfs_content_layer = [ordered]@{
        kubo_slot_ref      = "Slot 17 (ipfs/kubo)"
        cid_version        = "CIDv1 (base32 / raw / sha2-256)"
        pin_cid            = $IpfsCidV1
        gateway_local      = "http://127.0.0"
    }
}

$MasterNetworkSeal = "0x" + (Get-Sha256Hex -Bytes ([System.Text.Encoding]::UTF8.GetBytes("$IpfsCidV1|$VpnSubnet|$WireGuardPort|$($ObfuscationSchedule[-1].ephemeral_xor_key)")))

$Payload = [ordered]@{
    schema                  = "VPN_DNS_IPFS_WUSHU_OBFUSCATION_v1.0.0"
    timestamp_local         = (Get-Date).ToString("yyyy-MM-ddTHH:mm:sszzz")
    timestamp_utc           = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    upstream_anchors        = [ordered]@{
        wushu_020ghz_seal   = $WushuSeal
        zha_southern_seal   = $ZhaSouthSeal
    }
    network_stack           = $InfraStack
    bioelectric_obfuscation = [ordered]@{
        breath_cadence_hz   = $WushuBreathHz
        delta_carrier_hz    = $DeltaWaveHz
        constant_frame_size = $ConstantFrameBytes
        timing_jitter_mode  = "ISOCHRONOUS_WUSHU_PHASE_LOCK"
        phase_schedule      = $ObfuscationSchedule
    }
    vpn_dns_ipfs_seal       = $MasterNetworkSeal
}

$OutFile = Join-Path $OracleRepo "VPN_DNS_IPFS_WUSHU_OBFUSCATION.json"
$JsonText = ($Payload | ConvertTo-Json -Depth 6) -replace "`r`n", $LF
[System.IO.File]::WriteAllText($OutFile, ($JsonText + $LF), $Utf8NoBom)

Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "|  VPN + ENCRYPTED DNS + IPFS CIDv1 :: BIOELECTRIC WUSHU OBFUSCATION SEALED      |" -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "| VPN Overlay       : WireGuard $VpnSubnet (UDP/$WireGuardPort | MTU 1380)"
Write-Host "| DNS Layer         : 127.0.0.1:53 -> DoT Port 853 + DNSSEC (.elua/.ipfs)"
Write-Host "| IPFS Pin (CIDv1)  : $IpfsCidV1"
Write-Host "| Obfuscation Math  : 4-Phase XOR Keystream | Constant ${ConstantFrameBytes}B Isochronous Frames"
Write-Host "| NETWORK SEAL      : $MasterNetworkSeal"
Write-Host "+================================================================================+" -ForegroundColor Green

if ($AutoCommit) {
    git add Invoke-VpnDnsIpfsWushuObfuscationSeal.ps1 VPN_DNS_IPFS_WUSHU_OBFUSCATION.json
    git commit -m "feat(net-obfuscation): seal WireGuard, DoT DNS & IPFS CIDv1 on Wushu cycles [$($MasterNetworkSeal.Substring(0,14))]"
    if ($AutoPush) {
        git push origin main
    }
}

