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
<#
.SYNOPSIS
    Self-sufficient PowerShell 5.1 Git Merkle DAG + B-Tree Index + Trinity Witness
    Binds Circadian Bioelectric Data + robdoe.com + aiagency101.pw
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# 0. Initialize Safe Workspace & Content-Addressed Object Store
$workspace = Join-Path -Path $HOME -ChildPath "BioMerkleOracle"
$dagDir    = Join-Path -Path $workspace -ChildPath "dag_objects"
$stateFile = Join-Path -Path $workspace -ChildPath "trinity_dag_btree_state.json"

foreach ($dir in @($workspace, $dagDir)) {
    if (-not (Test-Path -Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
}
Set-Location -Path $workspace

# 1. Native Cryptographic Helpers (SHA-256 for Witness & SHA-1 for Authentic Git OIDs)
function Get-Sha256Hex {
    param([Parameter(Mandatory)][string]$InputString)
    $sha256 = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($InputString)
        return ([System.BitConverter]::ToString($sha256.ComputeHash($bytes)) -replace '-', '').ToLowerInvariant()
    }
    finally { $sha256.Dispose() }
}

function Convert-HexToBytes {
    param([Parameter(Mandatory)][string]$Hex)
    $bytes = New-Object byte[] ($Hex.Length / 2)
    for ($i = 0; $i -lt $Hex.Length; $i += 2) {
        $bytes[$i / 2] = [Convert]::ToByte($Hex.Substring($i, 2), 16)
    }
    return $bytes
}

# Authentic Git Object Writer ("blob", "tree", "commit") -> Returns 40-char Git OID
function Write-GitDagObject {
    param(
        [Parameter(Mandatory)][ValidateSet("blob", "tree", "commit")][string]$Type,
        [Parameter(Mandatory)][byte[]]$ContentBytes,
        [Parameter(Mandatory)][string]$ObjectStorePath
    )

    $headerString = "{0} {1}`0" -f $Type, $ContentBytes.Length
    $headerBytes  = [System.Text.Encoding]::ASCII.GetBytes($headerString)

    $fullObject = New-Object byte[] ($headerBytes.Length + $ContentBytes.Length)
    [Buffer]::BlockCopy($headerBytes, 0, $fullObject, 0, $headerBytes.Length)
    [Buffer]::BlockCopy($ContentBytes, 0, $fullObject, $headerBytes.Length, $ContentBytes.Length)

    $sha1 = [System.Security.Cryptography.SHA1]::Create()
    try {
        $oid = ([System.BitConverter]::ToString($sha1.ComputeHash($fullObject)) -replace '-', '').ToLowerInvariant()
    }
    finally { $sha1.Dispose() }

    # Persist content-addressed object to local DAG store
    $objPath = Join-Path -Path $ObjectStorePath -ChildPath $oid
    if (-not (Test-Path -Path $objPath)) {
        [System.IO.File]::WriteAllBytes($objPath, $fullObject)
    }

    return $oid
}

# 2. Balanced B-Tree Implementation (Order 4: Max 3 keys, 4 children per node)
function New-BTreeNode {
    param([bool]$IsLeaf = $true)
    return [PSCustomObject]@{
        IsLeaf   = $IsLeaf
        Keys     = New-Object System.Collections.Generic.List[object]
        Children = New-Object System.Collections.Generic.List[object]
    }
}

function Split-BTreeChild {
    param($ParentNode, [int]$ChildIndex)
    $t = 2 # Minimum degree (Order = 2t = 4)
    $fullChild = $ParentNode.Children[$ChildIndex]
    $newSibling = New-BTreeNode -IsLeaf $fullChild.IsLeaf

    # Median key moves up to parent
    $medianKey = $fullChild.Keys[$t - 1]

    # Copy upper keys to new sibling
    for ($j = $t; $j -lt $fullChild.Keys.Count; $j++) {
        $newSibling.Keys.Add($fullChild.Keys[$j])
    }
    $fullChild.Keys.RemoveRange($t - 1, $fullChild.Keys.Count - ($t - 1))

    # Copy upper children if internal node
    if (-not $fullChild.IsLeaf) {
        for ($j = $t; $j -lt $fullChild.Children.Count; $j++) {
            $newSibling.Children.Add($fullChild.Children[$j])
        }
        $fullChild.Children.RemoveRange($t, $fullChild.Children.Count - $t)
    }

    $ParentNode.Children.Insert($ChildIndex + 1, $newSibling)
    $ParentNode.Keys.Insert($ChildIndex, $medianKey)
}

function Insert-BTreeNonFull {
    param($Node, $Entry)
    $i = $Node.Keys.Count - 1

    if ($Node.IsLeaf) {
        $Node.Keys.Add($null)
        while ($i -ge 0 -and $Entry.hour_key -lt $Node.Keys[$i].hour_key) {
            $Node.Keys[$i + 1] = $Node.Keys[$i]
            $i--
        }
        $Node.Keys[$i + 1] = $Entry
    }
    else {
        while ($i -ge 0 -and $Entry.hour_key -lt $Node.Keys[$i].hour_key) { $i-- }
        $i++
        if ($Node.Children[$i].Keys.Count -eq 3) {
            Split-BTreeChild -ParentNode $Node -ChildIndex $i
            if ($Entry.hour_key -gt $Node.Keys[$i].hour_key) { $i++ }
        }
        Insert-BTreeNonFull -Node $Node.Children[$i] -Entry $Entry
    }
}

function Add-BTreeEntry {
    param($TreeState, $Entry)
    $root = $TreeState.Root
    if ($root.Keys.Count -eq 3) {
        $newRoot = New-BTreeNode -IsLeaf $false
        $newRoot.Children.Add($root)
        Split-BTreeChild -ParentNode $newRoot -ChildIndex 0
        $TreeState.Root = $newRoot
        Insert-BTreeNonFull -Node $newRoot -Entry $Entry
    }
    else {
        Insert-BTreeNonFull -Node $root -Entry $Entry
    }
}

# 3. Generate Circadian Bioelectric Telemetry + Git Blobs + B-Tree Nodes
$epochStart   = (Get-Date).Date.ToUniversalTime()
$treeEntries  = New-Object System.Collections.Generic.List[object]
$bTree        = [PSCustomObject]@{ Order = 4; Root = (New-BTreeNode -IsLeaf $true) }

for ($h = 0; $h -lt 24; $h++) {
    $timestamp     = $epochStart.AddHours($h).ToString("yyyy-MM-ddTHH:00:00Z")
    $radianPhase   = (2 * [Math]::PI * ($h - 8)) / 24.0
    $circadianWave = [Math]::Sin($radianPhase)
    $fluctuation   = [Math]::Cos($h * 1.618) * 1.25
    $magnitude     = [Math]::Round(45.0 + (22.5 * $circadianWave) + $fluctuation, 4)

    $fileName    = "hour_{0:D2}.bio" -f $h
    $blobPayload = "{0}|cycle_hr:{1:D2}|bio_mag_uV:{2}" -f $timestamp, $h, $magnitude
    $blobBytes   = [System.Text.Encoding]::UTF8.GetBytes($blobPayload)

    # Create Git Blob OID
    $blobOid = Write-GitDagObject -Type "blob" -ContentBytes $blobBytes -ObjectStorePath $dagDir

    $treeEntries.Add([PSCustomObject]@{
        mode = "100644"
        name = $fileName
        oid  = $blobOid
    })

    # Insert into B-Tree Index
    Add-BTreeEntry -TreeState $bTree -Entry ([PSCustomObject]@{
        hour_key    = $h
        timestamp   = $timestamp
        bio_mag_uV  = $magnitude
        git_blob_id = $blobOid
    })
}

# 4. Assemble Binary Git Tree Object (Sorted by filename per Git spec)
$sortedEntries = $treeEntries | Sort-Object -Property name
$treeStream = New-Object System.IO.MemoryStream
foreach ($entry in $sortedEntries) {
    $entryHeader = [System.Text.Encoding]::ASCII.GetBytes(("{0} {1}`0" -f $entry.mode, $entry.name))
    $rawOidBytes = Convert-HexToBytes -Hex $entry.oid
    $treeStream.Write($entryHeader, 0, $entryHeader.Length)
    $treeStream.Write($rawOidBytes, 0, $rawOidBytes.Length)
}
$gitTreeOid = Write-GitDagObject -Type "tree" -ContentBytes $treeStream.ToArray() -ObjectStorePath $dagDir
$treeStream.Dispose()

# 5. Chain to Previous Git Commit OID in DAG (if prior state exists)
$parentCommitOid = $null
if (Test-Path -Path $stateFile) {
    try {
        $prevState = Get-Content -Path $stateFile -Raw | ConvertFrom-Json
        $parentCommitOid = $prevState.git_merkle_dag.commit_oid
    }
    catch { $parentCommitOid = $null }
}

$unixSeconds = [int][double]::Parse((Get-Date -UFormat %s))
$commitLines = New-Object System.Collections.Generic.List[string]
$commitLines.Add("tree $gitTreeOid")
if ($parentCommitOid) {
    $commitLines.Add("parent $parentCommitOid")
}
$commitLines.Add("author BioOracle <oracle@robdoe.com> $unixSeconds +0000")
$commitLines.Add("committer BioOracle <oracle@robdoe.com> $unixSeconds +0000")
$commitLines.Add("")
$commitLines.Add("Circadian Bioelectric DAG & B-Tree Checkpoint")

$commitPayload = ($commitLines -join "`n")
$gitCommitOid  = Write-GitDagObject -Type "commit" -ContentBytes ([System.Text.Encoding]::UTF8.GetBytes($commitPayload)) -ObjectStorePath $dagDir

# 6. Domain Witnesses (robdoe.com & aiagency101.pw) + Final Trinity Seal
function Get-DomainWitness {
    param([string]$Domain)
    $dns = "offline_canonical"
    try {
        $ips = Resolve-DnsName -Name $Domain -Type A -ErrorAction Stop | Select-Object -ExpandProperty IPAddress
        if ($ips) { $dns = ($ips -join ",") }
    }
    catch { $dns = "unresolved_or_offline" }
    return [PSCustomObject]@{
        domain      = $Domain
        dns_state   = $dns
        anchor_hash = (Get-Sha256Hex -InputString ("02:domain:{0}|dns:{1}" -f $Domain, $dns))
    }
}

$bTreeJson    = $bTree.Root | ConvertTo-Json -Depth 12 -Compress
$bTreeRootSha = Get-Sha256Hex -InputString ("04:" + $bTreeJson)
$witnessRob   = Get-DomainWitness -Domain "robdoe.com"
$witnessAi    = Get-DomainWitness -Domain "aiagency101.pw"

$trinitySeal  = Get-Sha256Hex -InputString ("03:{0}:{1}:{2}:{3}" -f $gitCommitOid, $bTreeRootSha, $witnessRob.anchor_hash, $witnessAi.anchor_hash)

# 7. Export Complete DAG + B-Tree + Witness Manifest
$manifest = [PSCustomObject]@{
    protocol       = "git-dag-btree-trinity-ps51-v1"
    generated_utc  = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    trinity_seal   = $trinitySeal
    git_merkle_dag = [PSCustomObject]@{
        commit_oid  = $gitCommitOid
        parent_oid  = $parentCommitOid
        tree_oid    = $gitTreeOid
        blob_count  = $sortedEntries.Count
        object_dir  = $dagDir
    }
    btree_index    = [PSCustomObject]@{
        order          = $bTree.Order
        btree_root_sha = $bTreeRootSha
        root_node      = $bTree.Root
    }
    witness_anchors = [PSCustomObject]@{
        robdoe_com     = $witnessRob
        aiagency101_pw = $witnessAi
    }
}

$manifest | ConvertTo-Json -Depth 15 | Out-File -FilePath $stateFile -Encoding UTF8

Write-Host "`n=== GIT MERKLE DAG + B-TREE + TRINITY WITNESS ===" -ForegroundColor Cyan
Write-Host "Git Tree OID    : $gitTreeOid"
Write-Host "Git Commit OID  : $gitCommitOid (Parent: $(if ($parentCommitOid) { $parentCommitOid } else { 'GENESIS' }))"
Write-Host "B-Tree Root SHA : $bTreeRootSha (Order 4 Balanced)"
Write-Host "robdoe.com      : $($witnessRob.anchor_hash)"
Write-Host "aiagency101.pw  : $($witnessAi.anchor_hash)"
Write-Host "TRINITY SEAL    : $trinitySeal" -ForegroundColor Green
Write-Host "State Saved     : $stateFile`n" -ForegroundColor Yellow

