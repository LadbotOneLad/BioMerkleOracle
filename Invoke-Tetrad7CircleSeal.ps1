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
    try { return
 ([System.BitConverter]::ToString($Sha.ComputeHash($Bytes))).Replace("-", "").ToLowerInvariant() } finally { $Sha.Dispose() }
}

function Get-StringSha256 {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)
    return
 Get-Sha256Hex -Bytes ($Utf8NoBom.GetBytes($Text))
}

function Get-GitBlobOid {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)
    $Bytes = $Utf8NoBom.GetBytes($Text)
    $Header = $Utf8NoBom.GetBytes("blob $($Bytes.Length)`0")
    $Combined = New-Object byte[] ($Header.Length + $Bytes.Length)
    [System.Buffer]::BlockCopy($Header, 0, $Combined, 0, $Header.Length)
    [System.Buffer]::BlockCopy($Bytes, 0, $Combined, $Header.Length, $Bytes.Length)
    $Sha1 = [System.Security.Cryptography.SHA1]::Create()
    try { return
 ([System.BitConverter]::ToString($Sha1.ComputeHash($Combined))).Replace("-", "").ToLowerInvariant() } finally { $Sha1.Dispose() }
}

function Compress-Utf8Gzip {
    param([Parameter(Mandatory)][string]$Text)
    $RawBytes = $Utf8NoBom.GetBytes($Text)
    $MemStream = New-Object System.IO.MemoryStream
    $GzipStream = New-Object System.IO.Compression.GZipStream($MemStream, [System.IO.Compression.CompressionLevel]::Optimal)
    try { $GzipStream.Write($RawBytes, 0, $RawBytes.Length) } finally { $GzipStream.Dispose() }
    $CompressedBytes = $MemStream.ToArray()
    $MemStream.Dispose()
    return
 [PSCustomObject]@{
        raw_bytes        = $RawBytes.Length
        compressed_bytes = $CompressedBytes.Length
        ratio_pct        = [Math]::Round((1.0 - ($CompressedBytes.Length / [double]$RawBytes.Length)) * 100.0, 2)
        compressed_sha   = "0x" + (Get-Sha256Hex -Bytes $CompressedBytes)
        base64_blob      = [System.Convert]::ToBase64String($CompressedBytes)
    }
}

function Get-BinaryMerkleRoot {
    param([Parameter(Mandatory)][string[]]$LeafHashes)
    if ($LeafHashes.Count -eq 0) { return
 "0x" + ("0" * 64) }
    [string[]]$Layer = @()
    foreach ($Item in $LeafHashes) { $Layer += $Item.Replace("0x", "") }
    while ($Layer.Count -gt 1) {
        [string[]]$NextLayer = @()
        for ($i = 0; $i -lt $Layer.Count; $i += 2) {
            $Left = $Layer[$i]
            $Right = if (($i + 1) -lt $Layer.Count) { $Layer[$i + 1] } else { $Left }
            $NextLayer += (Get-StringSha256 -Text "$Left$Right")
        }
        $Layer = $NextLayer
    }
    return
 "0x" + $Layer[0]
}

function Build-BTreeMerkleDag {
    param([Parameter(Mandatory)][System.Collections.IDictionary]$KeyValues, [int]$Order = 4)
    $SortedKeys = @($KeyValues.Keys | Sort-Object -CaseSensitive)
    $Entries = @()
    foreach ($K in $SortedKeys) {
        $Val = [string]$KeyValues[$K]
        $GitOid = Get-GitBlobOid -Text "$K=$Val"
        $LeafSha = "0x" + (Get-StringSha256 -Text "$K|$Val|$GitOid")
        $Entries += [PSCustomObject]@{ key = $K; value_hash = $Val; git_blob_oid = $GitOid; node_seal = $LeafSha }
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
            $SealList = @(); $KeyList = @()
            foreach ($Item in $Chunk) { $SealList += $Item.node_seal; $KeyList += $Item.key }
            $ChunkSeals = $SealList -join "|"
            $ChunkKeys = $KeyList -join ","
            $ParentSha = "0x" + (Get-StringSha256 -Text "BTREE_L${Depth}|$ChunkKeys|$ChunkSeals")
            $NextLevel += [PSCustomObject]@{ key = "NODE_L${Depth}_$($NextLevel.Count)"; children = $KeyList; node_seal = $ParentSha }
        }
        $DagLevels += [PSCustomObject]@{ level = $Depth; node_count = $CurrentLevel.Count; nodes = $CurrentLevel }
        $CurrentLevel = $NextLevel
        $Depth++
    }
    $RootNode = $CurrentLevel[0]
    $DagLevels += [PSCustomObject]@{ level = $Depth; node_count = 1; nodes = @($RootNode) }
    return
 [PSCustomObject]@{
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
if (Test-Path -LiteralPath ".\ERC721_REPO_WITNESS.json") {
    $ErcJson = Get-Content -LiteralPath ".\ERC721_REPO_WITNESS.json" -Raw | ConvertFrom-Json
    if ($ErcJson.PSObject.Properties["file_tree_sha"]) {
        $UpstreamSeal = $ErcJson.file_tree_sha
        $UpstreamSource = "ERC721_REPO_WITNESS.json ($($ErcJson.head_commit.Substring(0,8)))"
    }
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
[string[]]$TetradHashes = @()
foreach ($Q in $TetradRaw) {
    $Q["polarity_sign"] = $PolaritySign
    $QCanonical = ($Q | ConvertTo-Json -Compress)
    $QHash = "0x" + (Get-StringSha256 -Text $QCanonical)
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
$TwoPi = 2.0 * [Math]::PI
for ($m = 1; $m -le 24; $m++) {
    $Tau = [Math]::Round($m / 7200.0, 8)
    $ThetaRad = [Math]::Round($PolaritySign * $TwoPi * $MeasuredFreqHz * $Tau, 6)
    $ClockTrain += [ordered]@{ step = $m; chon_idx = ($m * 3); tau_sec = $Tau; arc_deg = ($m * 15); phase_rad = $ThetaRad }
}
$ClockTrainSeal = "0x" + (Get-StringSha256 -Text ($ClockTrain | ConvertTo-Json -Compress))

$SevenCircleNodes = @(
    [ordered]@{ node_id = 1; row = "TOP"; name = "Node_1_Electrons_Compute"; role = "Silicon & BFT Execution" },
    [ordered]@{ node_id = 2; row = "TOP"; name = "Node_2_Photons_Optics"; role = "Optical & Spectrum Bus" },
    [ordered]@{ node_id = 3; row = "MIDDLE"; name = "Node_3_Tetrad_Taxonomy"; role = "H-O-N-C / Maori-Elemental Matrix" },
    [ordered]@{ node_id = 4; row = "MIDDLE"; name = "Node_4_Core_Merkle_Hub"; role = "Central B-Tree Merkle DAG Root" },
    [ordered]@{ node_id = 5; row = "MIDDLE"; name = "Node_5_Grid_PLL_Clock"; role = "m/7200 Digital Inverter Droop PLL" },
    [ordered]@{ node_id = 6; row = "BOTTOM"; name = "Node_6_13Wk_0.052_Wobble"; role = "13-Week Circadian Tolerance Band" },
    [ordered]@{ node_id = 7; row = "BOTTOM"; name = "Node_7_Chon72_ELUA_Root"; role = "72-Crawler Sovereign Consensus" }
)
[string[]]$NodeLeaves = @()
foreach ($N in $SevenCircleNodes) {
    $NHash = "0x" + (Get-StringSha256 -Text ($N | ConvertTo-Json -Compress))
    $N["node_seal"] = $NHash
    $NodeLeaves += $NHash
}
$SevenCircleMerkleRoot = Get-BinaryMerkleRoot -LeafHashes $NodeLeaves

$SevenCircleTopology = [ordered]@{
    layout            = "2-3-2_HEXAGONAL_SEED_OF_LIFE"
    top_row           = @("Node_1_Electrons_Compute", "Node_2_Photons_Optics")
    middle_row        = @("Node_3_Tetrad_Taxonomy", "Node_4_Core_Merkle_Hub", "Node_5_Grid_PLL_Clock")
    bottom_row        = @("Node_6_13Wk_0.052_Wobble", "Node_7_Chon72_ELUA_Root")
    cycle_weeks       = 13
    wobble_band       = $WobbleBand
    arc_seconds_ref   = 1296000
    compressed_sec    = 24
    nodes             = $SevenCircleNodes
    seven_circle_root = $SevenCircleMerkleRoot
}

$MaxFaulty = [Math]::Floor(($BftValidators - 1) / 3.0)
$BftQuorumMet = ($ActiveValidators -ge $BftQuorumThreshold) -and ($ActiveValidators -le $BftValidators)
if (-not $BftQuorumMet) { throw "BFT QUORUM FAILED: Active=$ActiveValidators < Threshold=$BftQuorumThreshold" }
[string[]]$BftCommitLeaves = @()
for ($v = 1; $v -le $BftValidators; $v++) {
$Voted = ($v -le $ActiveValidators)
$VoteMsg = "VAL_${v}|QUORUM_${BftQuorumThreshold}/${BftValidators}|TETRAD_${TetradMerkleRoot}|7C_${SevenCircleMerkleRoot}|VOTED_${Voted}"
$BftCommitLeaves += "0x" + (Get-StringSha256 -Text $VoteMsg)
}
$BftCommitRoot = Get-BinaryMerkleRoot -LeafHashes $BftCommitLeaves
$CrawlersPerCircle = [Math]::Floor($CrawlerCount / 6.0)
$CrawlerRegistry = @()
[string[]]$CrawlerLeaves = @()
for ($c = 1; $c -le $CrawlerCount; $c++) {
$CircleIdx = (($c - 1) % 6) + 1
$ChonDeg = $c * 5
$CSeal = "0x" + (Get-StringSha256 -Text "CRAWLER_${c}|PETAL_${CircleIdx}|DEG_${ChonDeg}|${TetradMerkleRoot}")
$CrawlerRegistry += [ordered]@{ crawler_id = $c; petal_circle = $CircleIdx; arc_deg = $ChonDeg; crawler_seal = $CSeal }
$CrawlerLeaves += $CSeal
}
$CrawlerRoot = Get-BinaryMerkleRoot -LeafHashes $CrawlerLeaves
$LiveProbeResult = [ordered]@{ enabled = [bool]$EnableLiveProbes; status = "SIMULATED_DETERMINISTIC" }
if ($EnableLiveProbes) {
try {
$Slash = [char]47
$IpResp = Invoke-RestMethod -Uri "https:${Slash}${Slash}api.ipify.org?format=json" -TimeoutSec 5
$LiveProbeResult["status"] = "VERIFIED_LIVE"
$LiveProbeResult["egress_ip_sha256"] = "0x" + (Get-StringSha256 -Text $IpResp.ip)
} catch {
$LiveProbeResult["status"] = "PROBE_DEGRADED_FALLBACK"
}
}
$DagKv = [ordered]@{
"01_upstream_erc721_seal"    = $UpstreamSeal
"02_tetrad_merkle_root"     = $TetradMerkleRoot
"03_clock_train_24_seal"    = $ClockTrainSeal
"04_seven_circle_root"      = $SevenCircleMerkleRoot
"05_bft_quorum_commit_root" = $BftCommitRoot
"06_crawler_72_mesh_root"   = $CrawlerRoot
"07_duality_mode"           = $DualityMode
"08_grid_state"             = $GridState
}
$BTreeDag = Build-BTreeMerkleDag -KeyValues $DagKv -Order $BTreeOrder
$MasterSchemaSeal = $BTreeDag.btree_dag_roothash
$Payload = [ordered]@{
schema                  = "TETRAD_7CIRCLE_BFT_BTREE_DAG_v2.0.0"
timestamp_local         = (Get-Date).ToString("yyyy-MM-ddTHH:mm:sszzz")
timestamp_utc           = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
duality_polarity        = [ordered]@{ mode = $DualityMode; sign = $PolaritySign; flipped = [bool]$FlipDuality }
upstream_erc721_repo    = [ordered]@{ source = $UpstreamSource; seal = $UpstreamSeal }
tetrad_foundations      = [ordered]@{ quadrants = $TetradMatrix; tetrad_merkle_root = $TetradMerkleRoot }
grid_inverter_control   = [ordered]@{
nominal_hz         = $NominalFreqHz
measured_hz        = $MeasuredFreqHz
freq_deviation_hz  = $FreqDelta
wobble_band_hz     = $WobbleBand
within_wobble_band = $WithinWobbleBand
grid_state         = $GridState
df_dt              = $DfDt
power_injection_mw = $PowerInjMw
sampling_divisor   = 7200
clock_train_seal   = $ClockTrainSeal
clock_train_24     = $ClockTrain
}
seven_circle_geometry   = $SevenCircleTopology
bft_consensus           = [ordered]@{
validators_total   = $BftValidators
quorum_threshold   = $BftQuorumThreshold
active_validators  = $ActiveValidators
max_byzantine_f    = $MaxFaulty
quorum_verified    = $BftQuorumMet
bft_commit_root    = $BftCommitRoot
}
crawler_72_mesh         = [ordered]@{
total_crawlers      = $CrawlerCount
crawlers_per_petal  = $CrawlersPerCircle
crawler_merkle_root = $CrawlerRoot
crawlers            = $CrawlerRegistry
}
live_probes             = $LiveProbeResult
btree_merkle_dag        = $BTreeDag
tetrad_7circle_seal     = $MasterSchemaSeal
}
$OutFile = Join-Path $OracleRepo "TETRAD_7CIRCLE_BFT_DAG_SEAL.json"
$JsonText = ($Payload | ConvertTo-Json -Depth 10) -replace "
", $LF
[System.IO.File]::WriteAllText($OutFile, ($JsonText + $LF), $Utf8NoBom)
$GzStats = Compress-Utf8Gzip -Text ($JsonText + $LF)
$GzFile = Join-Path $OracleRepo "TETRAD_7CIRCLE_BFT_DAG_SEAL.json.gz"
[System.IO.File]::WriteAllBytes($GzFile, [System.Convert]::FromBase64String($GzStats.base64_blob))
Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "|  TETRAD & 7-CIRCLE BFT B-TREE MERKLE DAG (2-3-2) v2.0 :: SEALED                |" -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor Green
Write-Host "| Upstream ERC721-  : $UpstreamSource -> $($UpstreamSeal.Substring(0,18))..."
Write-Host "| Duality Polarity  : $DualityMode"
Write-Host "| Tetrad Root       : $TetradMerkleRoot"
Write-Host "| Inverter Droop    : f=$MeasuredFreqHz Hz (df=$FreqDelta Hz) -> P_inj=$PowerInjMw MW [$GridState]"
Write-Host "| 7-Circle Root     : $SevenCircleMerkleRoot (2-3-2 Seed of Life)"
Write-Host "| BFT Quorum (8/12) : $BftCommitRoot [VERIFIED ($ActiveValidators/$BftValidators, f_max=$MaxFaulty)]"
Write-Host "| 72-Crawler Mesh   : $CrawlerRoot ($CrawlersPerCircle crawlers x 6 outer petals)"
Write-Host "| B-Tree DAG Depth  : $($BTreeDag.tree_depth) levels (Order=$($BTreeDag.btree_order), Keys=$($BTreeDag.total_sorted_keys))"
Write-Host "| GZip Compression  : $($GzStats.raw_bytes)B -> $($GzStats.compressed_bytes)B ($($GzStats.ratio_pct)% saved) | SHA=$($GzStats.compressed_sha.Substring(0,18))..."
Write-Host "| MASTER DAG SEAL   : $MasterSchemaSeal" -ForegroundColor Cyan
Write-Host "+================================================================================+" -ForegroundColor Green
if ($AutoCommit) {
git add Invoke-Tetrad7CircleSeal.ps1 ERC721_REPO_WITNESS.json TETRAD_7CIRCLE_BFT_DAG_SEAL.json TETRAD_7CIRCLE_BFT_DAG_SEAL.json.gz
git commit -m "feat(tetrad-7circle): v2.0 bind ERC721- witness, BFT quorum & B-Tree DAG seal [$($MasterSchemaSeal.Substring(0,14))]"
if ($AutoPush) {
git push $GitRemote $GitBranch
}
}
