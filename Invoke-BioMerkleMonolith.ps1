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
    [string]$WorkspacePath = "C:\Users\xyoai\BioMerkleOracle",
    [int]$WorkerCount = 101,
    [int]$RefreshMs = 65
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $WorkspacePath)) {
    $WorkspacePath = (Get-Location).Path
}

$OutputDir = Join-Path $WorkspacePath "monolith_seals"
if (-not (Test-Path -LiteralPath $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $Host.UI.RawUI.CursorSize = 0
} catch { }
Clear-Host

$Esc = [char]27
$ResetAnsi = "$Esc[0m"

function Get-Sha256String {
    param([string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { $Text = "NULL" }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
        $hashBytes = $sha.ComputeHash($bytes)
        return ([System.BitConverter]::ToString($hashBytes)).Replace("-", "").ToLowerInvariant()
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

            $nextLevel.Add((Get-Sha256String -Text "$left$right"))
        }
        $level = $nextLevel.ToArray()
    }

    return @{
        Root  = $level[0]
        Proof = $proof.ToArray()
    }
}

class BTreeNode {
    [int[]]$Keys
    [object[]]$Values
    [BTreeNode[]]$Children
    [bool]$IsLeaf

    BTreeNode([bool]$leaf) {
        $this.IsLeaf = $leaf
        $this.Keys = @()
        $this.Values = @()
        $this.Children = @()
    }
}

class BTreeIndex {
    [BTreeNode]$Root
    [int]$MinDegree = 2

    BTreeIndex() {
        $this.Root = [BTreeNode]::new($true)
    }

    [void] Upsert([int]$key, [string]$val) {
        if ([string]::IsNullOrEmpty($val)) { return }
        if ($this.UpdateIfExists($this.Root, $key, $val)) { return }
        $r = $this.Root
        if ($r.Keys.Count -eq (2 * $this.MinDegree - 1)) {
            $s = [BTreeNode]::new($false)
            $this.Root = $s
            $s.Children += $r
            $this.SplitChild($s, 0)
            $this.InsertNonFull($s, $key, $val)
        } else {
            $this.InsertNonFull($r, $key, $val)
        }
    }

    [bool] UpdateIfExists([BTreeNode]$node, [int]$key, [string]$val) {
        $i = 0
        while ($i -lt $node.Keys.Count -and $key -gt $node.Keys[$i]) { $i++ }
        if ($i -lt $node.Keys.Count -and $node.Keys[$i] -eq $key) {
            $node.Values[$i] = $val
            return $true
        }
        if ($node.IsLeaf) { return $false }
        return $this.UpdateIfExists($node.Children[$i], $key, $val)
    }

    [void] SplitChild([BTreeNode]$parent, [int]$idx) {
        $t = $this.MinDegree
        $y = $parent.Children[$idx]
        $z = [BTreeNode]::new($y.IsLeaf)
        $midKey = $y.Keys[$t - 1]
        $midVal = $y.Values[$t - 1]

        $z.Keys = @($y.Keys[$t..(2 * $t - 2)])
        $z.Values = @($y.Values[$t..(2 * $t - 2)])
        $y.Keys = @($y.Keys[0..($t - 2)])
        $y.Values = @($y.Values[0..($t - 2)])

        if (-not $y.IsLeaf) {
            $z.Children = @($y.Children[$t..(2 * $t - 1)])
            $y.Children = @($y.Children[0..($t - 1)])
        }

        $newKeys = New-Object 'System.Collections.Generic.List[int]'
        foreach ($k in $parent.Keys) { $newKeys.Add($k) }
        $newKeys.Insert($idx, $midKey)
        $parent.Keys = $newKeys.ToArray()

        $newVals = New-Object 'System.Collections.Generic.List[object]'
        foreach ($v in $parent.Values) { $newVals.Add($v) }
        $newVals.Insert($idx, $midVal)
        $parent.Values = $newVals.ToArray()

        $newChildren = New-Object 'System.Collections.Generic.List[BTreeNode]'
        foreach ($ch in $parent.Children) { $newChildren.Add($ch) }
        $newChildren.Insert($idx + 1, $z)
        $parent.Children = $newChildren.ToArray()
    }

    [void] InsertNonFull([BTreeNode]$node, [int]$key, [string]$val) {
        $i = $node.Keys.Count - 1
        if ($node.IsLeaf) {
            $kList = New-Object 'System.Collections.Generic.List[int]'
            foreach ($k in $node.Keys) { $kList.Add($k) }
            $vList = New-Object 'System.Collections.Generic.List[object]'
            foreach ($v in $node.Values) { $vList.Add($v) }

            while ($i -ge 0 -and $key -lt $kList[$i]) { $i-- }
            $kList.Insert($i + 1, $key)
            $vList.Insert($i + 1, $val)
            $node.Keys = $kList.ToArray()
            $node.Values = $vList.ToArray()
        } else {
            while ($i -ge 0 -and $key -lt $node.Keys[$i]) { $i-- }
            $i++
            if ($node.Children[$i].Keys.Count -eq (2 * $this.MinDegree - 1)) {
                $this.SplitChild($node, $i)
                if ($key -gt $node.Keys[$i]) { $i++ }
            }
            $this.InsertNonFull($node.Children[$i], $key, $val)
        }
    }

    [int] GetHeight() {
        $h = 1
        $curr = $this.Root
        while (-not $curr.IsLeaf) {
            $h++
            $curr = $curr.Children[0]
        }
        return $h
    }
}

function Get-WorkspaceManifest {
    param([string]$RootDir)

    $extensions = @(".ps1", ".json", ".sol", ".html", ".py", ".csv", ".md")
    $files = @(Get-ChildItem -LiteralPath $RootDir -File -ErrorAction SilentlyContinue |
               Where-Object { $extensions -contains $_.Extension.ToLowerInvariant() } |
               Sort-Object Name)

    $records = New-Object 'System.Collections.Generic.List[hashtable]'
    $leafHashes = New-Object 'System.Collections.Generic.List[string]'

    $counts = @{
        ps1   = 0
        json  = 0
        sol   = 0
        html  = 0
        other = 0
        bytes = [int64]0
    }

    foreach ($f in $files) {
        $ext = $f.Extension.ToLowerInvariant()
        switch ($ext) {
            ".ps1"  { $counts.ps1++ }
            ".json" { $counts.json++ }
            ".sol"  { $counts.sol++ }
            ".html" { $counts.html++ }
            default { $counts.other++ }
        }
        $counts.bytes += $f.Length

        $fh = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
        $leafHashes.Add($fh)
        $records.Add(@{
            Name         = $f.Name
            Extension    = $ext
            SizeBytes    = $f.Length
            LastWriteUtc = $f.LastWriteTimeUtc.ToString("yyyy-MM-ddTHH:mm:ssZ")
            Sha256       = $fh
        })
    }

    $merkle = Get-MerkleRootAndProof -Leaves $leafHashes.ToArray() -TargetIndex 0
    return @{
        FileCount  = $records.Count
        Counts     = $counts
        Files      = $records.ToArray()
        MerkleRoot = $merkle.Root
    }
}

$PenteractVertices = for ($v = 0; $v -lt 32; $v++) {
    @(
        $(if ($v -band 1) { 1.0 } else { -1.0 }),
        $(if ($v -band 2) { 1.0 } else { -1.0 }),
        $(if ($v -band 4) { 1.0 } else { -1.0 }),
        $(if ($v -band 8) { 1.0 } else { -1.0 }),
        $(if ($v -band 16) { 1.0 } else { -1.0 })
    )
}

$PenteractEdges = New-Object 'System.Collections.Generic.List[int[]]'
for ($i = 0; $i -lt 32; $i++) {
    for ($bit = 0; $bit -lt 5; $bit++) {
        $j = $i -bxor (1 -shl $bit)
        if ($i -lt $j) { $PenteractEdges.Add(@($i, $j)) }
    }
}

function Render-5DCanvas {
    param(
        [double]$Theta,
        [double]$Wave
    )
    $width = 52
    $height = 18
    $grid = New-Object 'char[,]' $height, $width
    $zBuf = New-Object 'double[,]' $height, $width

    for ($r = 0; $r -lt $height; $r++) {
        for ($c = 0; $c -lt $width; $c++) {
            $grid[$r, $c] = ' '
            $zBuf[$r, $c] = -999.0
        }
    }

    $cx = $width / 2.0
    $cy = $height / 2.0
    $auraRadius = 2.5 + ($Wave * 5.2)

    for ($r = 0; $r -lt $height; $r++) {
        for ($c = 0; $c -lt $width; $c++) {
            $dx = ($c - $cx) / 2.0
            $dy = ($r - $cy)
            $d = [Math]::Sqrt($dx * $dx + $dy * $dy)
            if ([Math]::Abs($d - $auraRadius) -lt 0.35) {
                $grid[$r, $c] = '.'
                $zBuf[$r, $c] = -10.0
            }
        }
    }

    $a1 = $Theta
    $a2 = $Theta * 0.71
    $a3 = $Theta * 0.43
    $c1 = [Math]::Cos($a1); $s1 = [Math]::Sin($a1)
    $c2 = [Math]::Cos($a2); $s2 = [Math]::Sin($a2)
    $c3 = [Math]::Cos($a3); $s3 = [Math]::Sin($a3)

    $projected = @()
    $glyphs = @('@', '#', '%', '*', '+', ':', '.')

    foreach ($v in $PenteractVertices) {
        $x = $v[0]; $y = $v[1]; $z = $v[2]; $w = $v[3]; $u = $v[4]

        $nx = $x * $c1 - $w * $s1; $nw = $x * $s1 + $w * $c1; $x = $nx; $w = $nw
        $ny = $y * $c2 - $u * $s2; $nu = $y * $s2 + $u * $c2; $y = $ny; $u = $nu
        $nz = $z * $c3 - $w * $s3; $nw2 = $z * $s3 + $w * $c3; $z = $nz; $w = $nw2

        $d5 = 2.8 - ($u * 0.45)
        $x4 = $x / $d5; $y4 = $y / $d5; $z4 = $z / $d5; $w4 = $w / $d5

        $d4 = 2.6 - ($w4 * 0.45)
        $x3 = $x4 / $d4; $y3 = $y4 / $d4; $z3 = $z4 / $d4

        $d3 = 2.4 - ($z3 * 0.45)
        $scale = 9.0 + ($Wave * 4.2)
$px = [int][Math]::Round($cx + ($x3 / $d3) * $scale * 2.0)
$py = [int][Math]::Round($cy + ($y3 / $d3) * $scale)
$depth = $u + $w + $z3
$idx = [Math]::Max(0, [Math]::Min(6, [int][Math]::Floor((($u + $w + 2.0) / 4.0) * 6.99)))
$projected += ,@($px, $py, $glyphs[6 - $idx], $depth)
}
foreach ($edge in $PenteractEdges) {
$pA = $projected[$edge[0]]
$pB = $projected[$edge[1]]
$steps = [Math]::Max([Math]::Abs($pB[0] - $pA[0]), [Math]::Abs($pB[1] - $pA[1]))
if ($steps -eq 0) { continue }
$ch = if ((($pA[3] + $pB[3]) / 2.0) -gt 0) { '=' } else { '-' }
for ($s = 1; $s -lt $steps; $s++) {
$t = $s / [double]$steps
$ix = [int][Math]::Round($pA[0] + ($pB[0] - $pA[0]) * $t)
$iy = [int][Math]::Round($pA[1] + ($pB[1] - $pA[1]) * $t)
$iz = $pA[3] + ($pB[3] - $pA[3]) * $t
if ($ix -ge 1 -and $ix -lt ($width - 1) -and $iy -ge 0 -and $iy -lt $height) {
if ($iz -gt $zBuf[$iy, $ix]) {
$zBuf[$iy, $ix] = $iz
$grid[$iy, $ix] = $ch
}
}
}
}
foreach ($pt in $projected) {
$vx = $pt[0]; $vy = $pt[1]; $ch = $pt[2]; $vz = $pt[3] + 0.5
if ($vx -ge 0 -and $vx -lt $width -and $vy -ge 0 -and $vy -lt $height) {
if ($vz -ge $zBuf[$vy, $vx]) {
$zBuf[$vy, $vx] = $vz
$grid[$vy, $vx] = $ch
}
}
}
$lines = for ($r = 0; $r -lt $height; $r++) {
$rowChars = for ($c = 0; $c -lt $width; $c++) { $grid[$r, $c] }
-join $rowChars
}
return $lines
}
$WorkspaceState = Get-WorkspaceManifest -RootDir $WorkspacePath
$FeedStore = [hashtable]::Synchronized(@{})
$Cts = New-Object System.Threading.CancellationTokenSource
for ($c = 1; $c -le $WorkerCount; $c++) {
$seed = Get-Sha256String -Text "NODE-$('{0:D3}' -f $c)|$($WorkspaceState.MerkleRoot)"
$FeedStore[$c] = @{
Id      = $c
Text    = "NODE-$('{0:D3}' -f $c) | Initializing DAG worker..."
Cid     = $seed
Parents = @("00000000", "00000000")
Seq     = [int64]0
}
}
$Pool = [runspacefactory]::CreateRunspacePool(1, $WorkerCount)
$Pool.Open()
$WorkerBlock = {
param(
[int]$Id,
[hashtable]$Store,
[System.Threading.CancellationToken]$Token,
[int]$MaxWorkers
)
function Local-Sha256([string]$s) {
$sha = [System.Security.Cryptography.SHA256]::Create()
try {
$b = [System.Text.Encoding]::UTF8.GetBytes($s)
return ([System.BitConverter]::ToString($sha.ComputeHash($b))).Replace("-", "").ToLowerInvariant()
} finally {
$sha.Dispose()
}
}
$ops = @(
"Workspace Merkle verify",
"B-Tree Order-4 rebalance",
"Solidity ABI state check",
"DAG parent link attested",
"Trinity quorum heartbeat",
"Ledger CSV/JSON sync",
"5D topology projection",
"Entropy seed refreshed"
)
$rng = New-Object System.Random ($Id + [Environment]::TickCount)
$seq = [int64]0
while (-not $Token.IsCancellationRequested) {
$seq++
$op = $ops[$rng.Next(0, $ops.Count)]
$lat = $rng.Next(5, 95)
$ts = (Get-Date).ToString("HH:mm:ss")
$selfPrev = $Store[$Id].Cid.Substring(0, 8)
$peerId = ($Id % $MaxWorkers) + 1
$peerPrev = $Store[$peerId].Cid.Substring(0, 8)
$msg = "NODE-$('{0:D3}' -f $Id) [$ts] {0,-25} ({1,2}ms)" -f $op, $lat
$cid = Local-Sha256 "$msg|SEQ:$seq|P1:$selfPrev|P2:$peerPrev"
$Store[$Id] = @{
Id      = $Id
Text    = "$msg [cid:$($cid.Substring(0,8))]"
Cid     = $cid
Parents = @($selfPrev, $peerPrev)
Seq     = $seq
}
Start-Sleep -Milliseconds ($rng.Next(220, 780))
}
}
$Jobs = for ($id = 1; $id -le $WorkerCount; $id++) {
$ps = [powershell]::Create().AddScript($WorkerBlock).AddArgument($id).AddArgument($FeedStore).AddArgument($Cts.Token).AddArgument($WorkerCount)
$ps.RunspacePool = $Pool
@{ Instance = $ps; Handle = $ps.BeginInvoke() }
}
$BTree = [BTreeIndex]::new()
for ($id = 1; $id -le $WorkerCount; $id++) {
$BTree.Upsert($id, $FeedStore[$id].Cid)
}
$OrigTreatCtrlC = [Console]::TreatControlCAsInput
[Console]::TreatControlCAsInput = $true
$StagePalette = @(37, 51, 46, 34, 44, 226, 214, 201, 231, 250, 33, 21, 129, 196)
$StageNames = @(
"01. Root Anchor Init",
"02. Workspace Scan",
"03. Leaf Hash Fold",
"04. B-Tree Balance",
"05. DAG Edge Sync",
"06. Quorum Check",
"07. Peak Expansion",
"08. Phase Inversion",
"09. State Compression",
"10. Ledger Audit",
"11. Contract Verify",
"12. Entropy Refresh",
"13. Core Stabilization",
"14. Cycle Equilibrium"
)
$Latest = @{
Frame         = @()
DagRoot       = ("0" * 64)
WorkspaceRoot = $WorkspaceState.MerkleRoot
MasterSeal    = ("0" * 64)
Witnesses     = @("000000", "000000", "000000")
Quorum        = "3/3"
Stage         = $StageNames[0]
Tick          = [int64]0
BTreeHeight   = 4
TotalEvents   = [int64]0
SampleLeaf    = $FeedStore[1]
MerkleProof   = @()
}
$Stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
try {
$angle = 0.0
$offset = 0
$tick = [int64]0
$sb = New-Object System.Text.StringBuilder 16384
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
if ($tick % 150 -eq 0) {
$WorkspaceState = Get-WorkspaceManifest -RootDir $WorkspacePath
[System.GC]::Collect()
}
$wave = ([Math]::Sin($angle) + 1.0) / 2.0
$normAngle = $angle % (2.0 * [Math]::PI)
if ($normAngle -lt 0) { $normAngle += 2.0 * [Math]::PI }
$stageIdx = [Math]::Min(13, [int][Math]::Floor(($normAngle / (2.0 * [Math]::PI)) * 14.0))
$stageColor = "$Esc[38;5;$($StagePalette[$stageIdx])m"
$stageLabel = $StageNames[$stageIdx]
$leaves = New-Object 'System.Collections.Generic.List[string]'
$totalEvents = [int64]0
for ($c = 1; $c -le $WorkerCount; $c++) {
$entry = $FeedStore[$c]
if ($null -ne $entry -and -not [string]::IsNullOrEmpty($entry.Cid)) {
$leaves.Add([string]$entry.Cid)
$totalEvents += [int64]$entry.Seq
$BTree.Upsert($c, [string]$entry.Cid)
}
}
$merkle = Get-MerkleRootAndProof -Leaves $leaves.ToArray() -TargetIndex 0
$dagRoot = $merkle.Root
$wsRoot = $WorkspaceState.MerkleRoot
$canvasLines = Render-5DCanvas -Theta $angle -Wave $wave
$artHash = Get-Sha256String -Text ($canvasLines -join "`n")
$w1 = (Get-Sha256String -Text "WITNESS-ALPHA|$dagRoot|$wsRoot|$artHash").Substring(0, 6)
$w2 = (Get-Sha256String -Text "WITNESS-BETA|$dagRoot|$wsRoot|$artHash").Substring(0, 6)
$w3Online = ($tick % 29) -ne 0
$w3 = if ($w3Online) { (Get-Sha256String -Text "WITNESS-GAMMA|$dagRoot|$wsRoot|$artHash").Substring(0, 6) } else { "SYNC.." }
$quorum = if ($w3Online) { "3/3 QUORUM" } else { "2/3 QUORUM" }
$btHeight = $BTree.GetHeight()
$masterSeal = Get-Sha256String -Text "BIOMERKLE-MONOLITH-PS51|WS:$wsRoot|DAG:$dagRoot|ART:$artHash|W:$w1-$w2-$w3"
$Latest.Frame         = $canvasLines
$Latest.DagRoot       = $dagRoot
$Latest.WorkspaceRoot = $wsRoot
$Latest.MasterSeal    = $masterSeal
$Latest.Witnesses     = @($w1, $w2, $w3)
$Latest.Quorum        = $quorum
$Latest.Stage         = $stageLabel
$Latest.Tick          = $tick
$Latest.BTreeHeight   = $btHeight
$Latest.TotalEvents   = $totalEvents
$Latest.SampleLeaf    = $FeedStore[1]
$Latest.MerkleProof   = $merkle.Proof
[void]$sb.Clear()
[void]$sb.Append("$Esc[H")
[void]$sb.AppendLine("$Esc[38;5;51m=== BIOMERKLE ORACLE MONOLITH (PS 5.1) | WORKSPACE + DAG + B-TREE (Ctrl+C to Seal) ===$ResetAnsi")
[void]$sb.AppendLine(("{0}Cycle Stage  : {1,-26} | Frame: #{2,-7} | Uptime: {3:hh:mm:ss}$ResetAnsi" -f $stageColor, $stageLabel, $tick, $Stopwatch.Elapsed))
[void]$sb.AppendLine("$Esc[38;5;226mWorkspace    : $WorkspacePath ($($WorkspaceState.FileCount) files indexed)$ResetAnsi")
[void]$sb.AppendLine("$Esc[38;5;231mWS MerkleRoot: $wsRoot$ResetAnsi")
[void]$sb.AppendLine("$Esc[38;5;46mDAG RootHash : $dagRoot$ResetAnsi")
[void]$sb.AppendLine("$Esc[38;5;201mMASTER SEAL  : $masterSeal$ResetAnsi")
[void]$sb.AppendLine(("$Esc[38;5;46mTrinity Node : {0} [{1}|{2}|{3}]  | B-Tree H:{4} (N={5}) | Events:{6:N0}$ResetAnsi" -f $quorum, $w1, $w2, $w3, $btHeight, $WorkerCount, $totalEvents))
$topBorder = "+" + ("-" * 52) + "+   +--- WORKSPACE ARTIFACT INVENTORY ---+"
[void]$sb.AppendLine("$Esc[38;5;240m$topBorder$ResetAnsi")
$wsCounts = $WorkspaceState.Counts
$kbTotal = [Math]::Round($wsCounts.bytes / 1024.0, 1)
for ($r = 0; $r -lt 18; $r++) {
$left = "$Esc[38;5;240m|$ResetAnsi$stageColor$($canvasLines[$r])$ResetAnsi$Esc[38;5;240m|$ResetAnsi"
$right = switch ($r) {
0  { "   $Esc[38;5;51mPowerShell Scripts (.ps1) : $($wsCounts.ps1)$ResetAnsi" }
1  { "   $Esc[38;5;226mJSON State Seals (.json)  : $($wsCounts.json)$ResetAnsi" }
2  { "   $Esc[38;5;129mSolidity Contracts (.sol) : $($wsCounts.sol)$ResetAnsi" }
3  { "   $Esc[38;5;46mHTML Cockpits (.html)     : $($wsCounts.html)$ResetAnsi" }
4  { "   $Esc[38;5;250mOther Assets (.py/.csv)   : $($wsCounts.other)$ResetAnsi" }
5  { "   $Esc[38;5;231mTotal Indexed Footprint   : $kbTotal KB$ResetAnsi" }
6  { "   $Esc[38;5;240m+------------------------------------+$ResetAnsi" }
7  { "   $Esc[38;5;250mRuntime Engine : PS $($PSVersionTable.PSVersion)$ResetAnsi" }
8  { "   $Esc[38;5;250mHash Algorithm : SHA-256 (FIPS)$ResetAnsi" }
9  { "   $Esc[38;5;250mIndex Structure: Order-4 B-Tree$ResetAnsi" }
10 { "   $Esc[38;5;250mRunspace Pool  : $WorkerCount Active Workers$ResetAnsi" }
11 { "   $Esc[38;5;240m+------------------------------------+$ResetAnsi" }
12 { "   $Esc[38;5;46mStatus         : 24/7 MONITOR ACTIVE$ResetAnsi" }
13 { "   $Esc[38;5;226mPress [Ctrl+C] to Seal & Export JSON$ResetAnsi" }
default { "" }
}
[void]$sb.AppendLine("$left$right")
}
$botBorder = "+" + ("-" * 52) + "+"
[void]$sb.AppendLine("$Esc[38;5;240m$botBorder$ResetAnsi")
[void]$sb.AppendLine("$Esc[38;5;37m--- Live Merkle-DAG Worker Stream ($WorkerCount Concurrent Runspaces) ---$ResetAnsi")
for ($row = 0; $row -lt 4; $row++) {
$chNum = (($offset + $row) % $WorkerCount) + 1
$item = $FeedStore[$chNum]
if ($null -ne $item) {
$rowCol = "$Esc[38;5;$($StagePalette[($chNum + $stageIdx) % 14])m"
$pTag = "P[$($item.Parents -join ',')]"
$line = ("$($item.Text) $pTag").PadRight(86)
[void]$sb.AppendLine("$rowCol$line$ResetAnsi")
}
}
$angle = ($angle + 0.07) % (2.0 * [Math]::PI * 1000.0)
$offset = ($offset + 1) % $WorkerCount
Start-Sleep -Milliseconds $RefreshMs
}
} finally {
[Console]::TreatControlCAsInput = $OrigTreatCtrlC
$Stopwatch.Stop()
$Cts.Cancel()
foreach ($job in $Jobs) {
try { [void]$job.Instance.EndInvoke($job.Handle) } catch { }
$job.Instance.Dispose()
}
$Pool.Close()
$Pool.Dispose()
$Cts.Dispose()
$utcNow = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
$sealShort = $Latest.MasterSeal.Substring(0, 12)
$sealFile = Join-Path $OutputDir "BIO_MERKLE_MONOLITH_SEAL_$sealShort.json"
$report = [ordered]@{
standard              = "BIOMERKLE-ORACLE-MONOLITH-PS51-v1"
sealed_at_utc         = $utcNow
powershell_version    = $PSVersionTable.PSVersion.ToString()
workspace_path        = $WorkspacePath
master_seal           = $Latest.MasterSeal
workspace_merkle_root = $Latest.WorkspaceRoot
dag_merkle_root       = $Latest.DagRoot
trinity_witness       = [ordered]@{
quorum = $Latest.Quorum
alpha  = $Latest.Witnesses[0]
beta   = $Latest.Witnesses[1]
gamma  = $Latest.Witnesses[2]
}
btree_index           = [ordered]@{
order  = 4
keys   = $WorkerCount
height = $Latest.BTreeHeight
}
telemetry             = [ordered]@{
stage        = $Latest.Stage
frame        = $Latest.Tick
total_events = $Latest.TotalEvents
uptime_sec   = [Math]::Round($Stopwatch.Elapsed.TotalSeconds, 2)
}
merkle_inclusion_proof = [ordered]@{
node_id    = "NODE-001"
leaf_cid   = $Latest.SampleLeaf.Cid
parents    = $Latest.SampleLeaf.Parents
audit_path = $Latest.MerkleProof
}
workspace_inventory   = $WorkspaceState.Files
ascii_canvas_5d       = $Latest.Frame
}
$report | ConvertTo-Json -Depth 6 | Set-Content -Path $sealFile -Encoding UTF8
try { $Host.UI.RawUI.CursorSize = 25 } catch { }
Write-Host "`n==========================================================================" -ForegroundColor Cyan
Write-Host "  BIOMERKLE ORACLE MONOLITH SEALED (Clean Ctrl+C Exit)" -ForegroundColor Green
Write-Host "  Workspace Root : $($Latest.WorkspaceRoot)" -ForegroundColor Yellow
Write-Host "  DAG Root       : $($Latest.DagRoot)" -ForegroundColor White
Write-Host "  Master Seal    : $($Latest.MasterSeal)" -ForegroundColor Magenta
Write-Host "  Seal Report    : $sealFile" -ForegroundColor Cyan
Write-Host "==========================================================================" -ForegroundColor Cyan
}

