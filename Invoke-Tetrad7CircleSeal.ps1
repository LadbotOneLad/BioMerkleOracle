[CmdletBinding()]
param(
    [string]$OracleRepo = "C:\Users\xyoai\BioMerkleOracle",
    [double]$NominalFreqHz = 50.0,
    [double]$MeasuredFreqHz = 50.02,
    [double]$DfDt = 0.005,
    [double]$Kf = 12.0,
    [double]$Kp = 25.0,
    [int]$BftValidators = 12,
    [int]$BftQuorumThreshold = 8,
    [int]$ActiveValidators = 12,
    [int]$CrawlerCount = 72,
    [int]$BTreeOrder = 4,
    [string]$GenesisMintRoot = "0xece7d5acd361c226fac6f9b3b1138a7fa965eecc7c3d83ba6d5bde627811bc3e",
    [string]$AuthorityBridge = "0xf58f29f0ed5dd0d2239f4240e7c59200c2c8b200c1daba3c356f8860850238f4",
    [string]$KdpAsin = "B0-GENESIS-KDP",
    [int]$KdpUnitsSold = 1,
    [double]$KdpListPriceAud = 14.99,
    [double]$KdpRoyaltyRate = 0.70,
    [double]$KdpPrintingCostAud = 0.00,
    [switch]$EnableLiveProbes,
    [switch]$FlipDuality,
    [string]$GitRemote = "origin",
    [string]$GitBranch = "main",
    [switch]$AutoCommit,
    [switch]$AutoPush
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $OracleRepo)) { throw "Oracle repository path not found: $OracleRepo" }
Set-Location -LiteralPath $OracleRepo

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$LF = [string][char]10

function Get-Sha256Hex {
    param([Parameter(Mandatory)][byte[]]$Bytes)
    $Sha = [System.Security.Cryptography.SHA256]::Create()
    try { return ([System.BitConverter]::ToString($Sha.ComputeHash($Bytes))).Replace("-", "").ToLowerInvariant() } finally { $Sha.Dispose() }
}

function Get-StringSha256 {
    param([Parameter(Mandatory)][string]$Text)
    return Get-Sha256Hex -Bytes ($Utf8NoBom.GetBytes($Text))
}

function Get-GitBlobOid {
    param([Parameter(Mandatory)][string]$Text)
    $Bytes = $Utf8NoBom.GetBytes($Text)
    $Header = $Utf8NoBom.GetBytes("blob $($Bytes.Length)`0")
    $Combined = New-Object byte[] ($Header.Length + $Bytes.Length)
    [System.Buffer]::BlockCopy($Header, 0, $Combined, 0, $Header.Length)
    [System.Buffer]::BlockCopy($Bytes, 0, $Combined, $Header.Length, $Bytes.Length)
    $Sha1 = [System.Security.Cryptography.SHA1]::Create()
    try { return ([System.BitConverter]::ToString($Sha1.ComputeHash($Combined))).Replace("-", "").ToLowerInvariant() } finally { $Sha1.Dispose() }
}

function Compress-Utf8Gzip {
    param([Parameter(Mandatory)][string]$Text)
    $RawBytes = $Utf8NoBom.GetBytes($Text)
    $MemStream = New-Object System.IO.MemoryStream
    $GzipStream = New-Object System.IO.Compression.GZipStream($MemStream, [System.IO.Compression.CompressionLevel]::Optimal)
    try { $GzipStream.Write($RawBytes, 0, $RawBytes.Length) } finally { $GzipStream.Dispose() }
    $CompressedBytes = $MemStream.ToArray()
    $MemStream.Dispose()
    return [ordered]@{
        raw_bytes        = $RawBytes.Length
        compressed_bytes = $CompressedBytes.Length
        ratio_pct        = [Math]::Round((1.0 - ($CompressedBytes.Length / [double]$RawBytes.Length)) * 100.0, 2)
        compressed_sha   = "0x" + (Get-Sha256Hex -Bytes $CompressedBytes)
        base64_blob      = [System.Convert]::ToBase64String($CompressedBytes)
    }
}

function Get-BinaryMerkleRoot {
    param([Parameter(Mandatory)][string[]]$LeafHashes)
    if ($LeafHashes.Count -eq 0) { return "0x" + ("0" * 64) }
    $Layer = @($LeafHashes | ForEach-Object { $_.Replace("0x", "") })
    while ($Layer.Count -gt 1) {
        $NextLayer = @()
        for ($i = 0; $i -lt $Layer.Count; $i += 2) {
            $Left = $Layer[$i]
            $Right = if (($i + 1) -lt $Layer.Count) { $Layer[$i + 1] } else { $Left }
            $NextLayer += (Get-StringSha256 -Text "$Left$Right")
        }
        $Layer = $NextLayer
    }
    return "0x" + $Layer[0]
}

function Build-BTreeMerkleDag {
    param([Parameter(Mandatory)][System.Collections.IDictionary]$KeyValues, [int]$Order = 4)
    $SortedKeys = @($KeyValues.Keys | Sort-Object -CaseSensitive)
    $Entries = @()
    foreach ($K in $SortedKeys) {
        $Val = [string]$KeyValues[$K]
        $GitOid = Get-GitBlobOid -Text "$K=$Val"
        $LeafSha = "0x" + (Get-StringSha256 -Text "$K|$Val|$GitOid")
        $Entries += [ordered]@{ key = $K; value_hash = $Val; git_blob_oid = $GitOid; node_seal = $LeafSha }
    }
    $MaxKeys = [Math]::Max($Order - 1, 2)
    $CurrentLevel = @($Entries)
    $Depth = 0
    $DagLevels = @()
    while ($CurrentLevel.Count -gt 1) {
        $NextLevel = @()
        for ($i = 0; $i -lt $CurrentLevel.Count; $i += $MaxKeys) {
            $EndIdx = [Math]::Min($i + $MaxKeys - 1, $CurrentLevel.Count - 1)
            $Chunk = @($CurrentLevel[$i..$EndIdx])
            $ChunkSeals = ($Chunk | ForEach-Object { $_.node_seal }) -join "|"
            $ChunkKeys = ($Chunk | ForEach-Object { $_.key }) -join ","
            $ParentSha = "0x" + (Get-StringSha256 -Text "BTREE_L${Depth}|$ChunkKeys|$ChunkSeals")
            $NextLevel += [ordered]@{ key = "NODE_L${Depth}_$($NextLevel.Count)"; children = @($Chunk | ForEach-Object { $_.key }); node_seal = $ParentSha }
        }
        $DagLevels += [ordered]@{ level = $Depth; node_count = $CurrentLevel.Count; nodes = $CurrentLevel }
        $CurrentLevel = $NextLevel
        $Depth++
    }
    $RootNode = $CurrentLevel[0]
    $DagLevels += [ordered]@{ level = $Depth; node_count = 1; nodes = @($RootNode) }
    return [ordered]@{
        btree_order        = $Order
        max_keys_per_node  = $MaxKeys
        tree_depth         = $Depth + 1
        total_sorted_keys  = $Entries.Count
        btree_dag_roothash = $RootNode.node_seal
        leaf_index         = $Entries
        dag_levels         = $DagLevels
    }
}

$UpstreamSeal = "0x" + ("0" * 64)
$UpstreamSource = "GENESIS_FALLBACK"
if (Test-Path -LiteralPath ".\VPN_DNS_IPFS_WUSHU_OBFUSCATION.json") {
    $NetJson = Get-Content -LiteralPath ".\VPN_DNS_IPFS_WUSHU_OBFUSCATION.json" -Raw | ConvertFrom-Json
    if ($NetJson.PSObject.Properties["vpn_dns_ipfs_seal"]) {
        $UpstreamSeal = $NetJson.vpn_dns_ipfs_seal
        $UpstreamSource = "VPN_DNS_IPFS_WUSHU_OBFUSCATION.json"
    }
}

$GenesisMintSeal = "0x" + (Get-StringSha256 -Text "$GenesisMintRoot|$AuthorityBridge|$UpstreamSeal")
$GenesisMintBlock = [ordered]@{
    genesis_mint_root = $GenesisMintRoot
    authority_bridge  = $AuthorityBridge
    upstream_source   = $UpstreamSource
    upstream_seal     = $UpstreamSeal
    genesis_mint_seal = $GenesisMintSeal
}

$KdpNetUnitRoyalty = [Math]::Max(0.0, [Math]::Round(($KdpListPriceAud * $KdpRoyaltyRate) - $KdpPrintingCostAud, 4))
$KdpTotalRoyaltyAud = [Math]::Round($KdpNetUnitRoyalty * $KdpUnitsSold, 2)
$KdpCanonical = "$KdpAsin|$KdpUnitsSold|$KdpListPriceAud|$KdpRoyaltyRate|$KdpPrintingCostAud|$KdpTotalRoyaltyAud|$GenesisMintRoot"
$KdpRoyaltySeal = "0x" + (Get-StringSha256 -Text $KdpCanonical)

$KdpRoyaltyLedger = [ordered]@{
    asin                 = $KdpAsin
    currency             = "AUD"
    units_sold           = $KdpUnitsSold
    list_price_aud       = $KdpListPriceAud
    royalty_rate         = $KdpRoyaltyRate
    printing_cost_aud    = $KdpPrintingCostAud
    net_unit_royalty_aud = $KdpNetUnitRoyalty
    total_royalty_aud    = $KdpTotalRoyaltyAud
    kdp_royalty_seal     = $KdpRoyaltySeal
}

$PolaritySign = if ($FlipDuality) { -1 } else { 1 }
$DualityMode = if ($FlipDuality) { "INVERTED_CONJUGATE_OMEGA (-1)" } else { "DIRECT_PHASE_ALPHA (+1)" }

$TetradRaw = @(
    [ordered]@{ quadrant = 1; maori_realm = "Te Kore (Potential)"; maori_wind = "Hau Raki (North)"; element = "Hydrogen (H)"; valence_bonds = 1; ion_channel = "Na+"; system_pillar = "Identity"; tolerance_ref = 0.034 },
    [ordered]@{ quadrant = 2; maori_realm = "Te Po (Becoming)"; maori_wind = "Hau Rawhiti (East)"; element = "Oxygen (O)"; valence_bonds = 2; ion_channel = "K+"; system_pillar = "Network"; tolerance_ref = 0.052 },
    [ordered]@{ quadrant = 3; maori_realm = "Te Ao (Form)"; maori_wind = "Hau Tonga (South)"; element = "Nitrogen (N)"; valence_bonds = 3; ion_channel = "Ca2+"; system_pillar = "Silicon"; tolerance_ref = 0.075 },
    [ordered]@{ quadrant = 4; maori_realm = "Te Ao Marama (Illumination)"; maori_wind = "Hau Hauauru (West)"; element = "Carbon (C)"; valence_bonds = 4; ion_channel = "Cl-"; system_pillar = "Memory"; tolerance_ref = 0.150 }
)
if ($FlipDuality) { [array]::Reverse($TetradRaw) }

$TetradMatrix = @()
$TetradHashes = @()
foreach ($Q in $TetradRaw) {
    $Q["polarity_sign"] = $PolaritySign
    $QHash = "0x" + (Get-StringSha256 -Text ($Q | ConvertTo-Json -Compress))
    $Q["quadrant_seal"] = $QHash
    $TetradMatrix += $Q
    $TetradHashes += $QHash
}
$TetradMerkleRoot = Get-BinaryMerkleRoot -LeafHashes $TetradHashes

$WobbleBand = 0.052
$FreqDelta = [Math]::Round($MeasuredFreqHz - $NominalFreqHz, 6)
$PowerInjMw = [Math]::Round($PolaritySign * ((-$Kf * $DfDt) - ($Kp * $FreqDelta)), 6)
$WithinWobbleBand = ([Math]::Abs($FreqDelta) -le $WobbleBand)
$GridState = if ($WithinWobbleBand) { "PHASE_LOCKED_WITHIN_0.052" } else { "DROOP_COMPENSATING" }

$ClockTrain = @()
$ClockHashes = @()
$TwoPi = 2.0 * [Math]::PI
for ($m = 1; $m -le 24; $m++) {
    $Tau = [Math]::Round($m / 7200.0, 8)
    $ThetaRad = [Math]::Round($PolaritySign * $TwoPi * $MeasuredFreqHz * $Tau, 6)
    $StepObj = [ordered]@{ step = $m; chon_idx = ($m * 3); tau_sec = $Tau; arc_deg = ($m * 15); theta_rad = $ThetaRad }
    $StepHash = "0x" + (Get-StringSha256 -Text ($StepObj | ConvertTo-Json -Compress))
    $StepObj["step_seal"] = $StepHash
    $ClockTrain += $StepObj
    $ClockHashes += $StepHash
}
$ClockMerkleRoot = Get-BinaryMerkleRoot -LeafHashes $ClockHashes

$QuorumMet = ($ActiveValidators -ge $BftQuorumThreshold)
$BftState = if ($QuorumMet) { "BFT_QUORUM_LOCKED ($ActiveValidators/$BftValidators)" } else { "BFT_DEGRADED ($ActiveValidators/$BftValidators)" }

$ValidatorVotes = @()
$VoteHashes = @()
for ($v = 1; $v -le $BftValidators; $v++) {
    $IsActive = ($v -le $ActiveValidators)
    $AngleDeg = [Math]::Round(($v - 1) * (360.0 / $BftValidators), 2)
    $VoteHash = "0x" + (Get-StringSha256 -Text "VAL_$v|$IsActive|$AngleDeg|$GenesisMintSeal|$KdpRoyaltySeal|$TetradMerkleRoot|$ClockMerkleRoot")
    $ValidatorVotes += [ordered]@{ validator_id = $v; active = $IsActive; phase_angle_deg = $AngleDeg; vote_seal = $VoteHash }
    if ($IsActive) { $VoteHashes += $VoteHash }
}
$BftQuorumRoot = Get-BinaryMerkleRoot -LeafHashes $VoteHashes

$ProbeData = [ordered]@{ enabled = [bool]$EnableLiveProbes; git_head = "SKIPPED"; cpu_load_pct = $null }
if ($EnableLiveProbes) {
    $GitHead = "UNINITIALIZED"; try { $GitHead = (git rev-parse HEAD 2>$null).Trim() } catch {}
    $CpuPct = $null; try { $CpuPct = (Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average } catch {}
    $ProbeData = [ordered]@{ enabled = $true; git_head = $GitHead; cpu_load_pct = $CpuPct }
}

$DagKeyValues = [ordered]@{
    "01_upstream_seal"      = $UpstreamSeal
    "02_genesis_mint_seal"  = $GenesisMintSeal
    "03_kdp_royalty_seal"   = $KdpRoyaltySeal
    "04_duality_mode"       = $DualityMode
    "05_tetrad_merkle_root" = $TetradMerkleRoot
    "06_clock_merkle_root"  = $ClockMerkleRoot
    "07_bft_quorum_root"    = $BftQuorumRoot
    "08_grid_state"         = "$GridState|P_inj=$PowerInjMw"
    "09_crawler_lattice"    = "CHON_$CrawlerCount"
}
$BTreeDag = Build-BTreeMerkleDag -KeyValues $DagKeyValues -Order $BTreeOrder

$MasterCanonical = "$GenesisMintSeal|$KdpRoyaltySeal|$TetradMerkleRoot|$ClockMerkleRoot|$BftQuorumRoot|$($BTreeDag.btree_dag_roothash)"
$MasterSeal = "0x" + (Get-StringSha256 -Text $MasterCanonical)

$CorePayload = [ordered]@{
    schema                = "TETRAD_7CIRCLE_GENESIS_KDP_ORACLE_v2.1.0"
    timestamp_local       = (Get-Date).ToString("yyyy-MM-ddTHH:mm:sszzz")
    timestamp_utc         = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    genesis_mint          = $GenesisMintBlock
    kdp_royalties         = $KdpRoyaltyLedger
    duality_mode          = $DualityMode
    tetrad_merkle_root    = $TetradMerkleRoot
    tetrad_foundations    = $TetradMatrix
    grid_inverter_control = [ordered]@{
        nominal_hz         = $NominalFreqHz
        measured_hz        = $MeasuredFreqHz
        freq_deviation_hz  = $FreqDelta
        df_dt              = $DfDt
        power_injection_mw = $PowerInjMw
        grid_state         = $GridState
        clock_merkle_root  = $ClockMerkleRoot
        clock_train_24     = $ClockTrain
    }
    bft_consensus         = [ordered]@{
        validators_total  = $BftValidators
        quorum_threshold  = $BftQuorumThreshold
        active_validators = $ActiveValidators
        quorum_met        = $QuorumMet
        bft_state         = $BftState
        bft_quorum_root   = $BftQuorumRoot
        votes             = $ValidatorVotes
    }
    live_probes           = $ProbeData
    btree_merkle_dag      = $BTreeDag
    master_oracle_seal    = $MasterSeal
}

$CorePayload["gzip_archive"] = Compress-Utf8Gzip -Text ($CorePayload | ConvertTo-Json -Depth 8 -Compress)
$OutFile = Join-Path $OracleRepo "TETRAD_7CIRCLE_SCHEMA_SEAL.json"
$FinalJson = ($CorePayload | ConvertTo-Json -Depth 8) -replace "`r`n", $LF
[System.IO.File]::WriteAllText($OutFile, ($FinalJson + $LF), $Utf8NoBom)

Write-Host "MASTER SEAL: $MasterSeal" -ForegroundColor Green
Write-Host "KDP ROYALTY: `$$KdpTotalRoyaltyAud AUD ($KdpRoyaltySeal)" -ForegroundColor Cyan

if ($AutoCommit) {
    if (-not $QuorumMet) { throw "Refusing AutoCommit: BFT Quorum not met." }
    git add Invoke-Tetrad7CircleSeal.ps1 TETRAD_7CIRCLE_SCHEMA_SEAL.json
    git commit -m "feat(oracle-v2.1): seal genesis mint & kdp royalties [$($MasterSeal.Substring(0,14))]"
    if ($AutoPush) { git push $GitRemote $GitBranch }
}
