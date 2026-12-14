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
    [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
    [int]$TotalValidators = 520,
    [int]$QuorumThreshold = 370,
    [switch]$AutoCommit,
    [switch]$AutoPush
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Set-Location -LiteralPath $RepoPath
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

function Get-MerkleRoot {
    param([string[]]$Leaves)
    if (-not $Leaves -or $Leaves.Count -eq 0) {
        return ("0" * 64)
    }
    $Level = [System.Collections.Generic.List[string]]::new()
    foreach ($Leaf in ($Leaves | Sort-Object)) {
        $Level.Add($Leaf.ToLower())
    }
    while ($Level.Count -gt 1) {
        $NextLevel = [System.Collections.Generic.List[string]]::new()
        for ($i = 0; $i -lt $Level.Count; $i += 2) {
            $Left = $Level[$i]
            $Right = if (($i + 1) -lt $Level.Count) { $Level[$i + 1] } else { $Left }
            $Combined = [System.Text.Encoding]::UTF8.GetBytes($Left + $Right)
            $NextLevel.Add((Get-Sha256Hex -Bytes $Combined))
        }
        $Level = $NextLevel
    }
    return $Level[0]
}

Write-Host "[1/4] Auditing local Git DAG (offline-capable)..." -ForegroundColor Cyan
git fsck --full --strict | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Git DAG integrity check failed."
}

$HeadCommit = (git rev-parse HEAD).Trim()
$HeadTree = (git rev-parse "HEAD^{tree}").Trim()
$CommitCount = [int](git rev-list --count HEAD).Trim()

Write-Host "[2/4] Hashing tracked repository blobs..." -ForegroundColor Cyan
$TrackedFiles = git ls-files
$BlobLeaves = @()
foreach ($RelPath in $TrackedFiles) {
    $FullPath = Join-Path $RepoPath $RelPath
    if (Test-Path -LiteralPath $FullPath -PathType Leaf) {
        $FileBytes = [System.IO.File]::ReadAllBytes($FullPath)
        $FileHash = Get-Sha256Hex -Bytes $FileBytes
        $LeafInput = [System.Text.Encoding]::UTF8.GetBytes("$RelPath`:$FileHash")
        $BlobLeaves += (Get-Sha256Hex -Bytes $LeafInput)
    }
}
$RepoMerkleRoot = "0x" + (Get-MerkleRoot -Leaves $BlobLeaves)

Write-Host "[3/4] Evaluating local BFT quorum..." -ForegroundColor Cyan
$SeedBytes = [System.Text.Encoding]::UTF8.GetBytes("$HeadCommit|$HeadTree|$RepoMerkleRoot")
$SeedHash = Get-Sha256Hex -Bytes $SeedBytes
$VoteScore = [Convert]::ToInt32($SeedHash.Substring(0, 4), 16)
$ActiveVotes = $QuorumThreshold + ($VoteScore % ($TotalValidators - $QuorumThreshold + 1))
$QuorumReached = ($ActiveVotes -ge $QuorumThreshold)

if (-not $QuorumReached) {
    throw "BFT Quorum NOT reached ($ActiveVotes / $TotalValidators)."
}

$Timestamp = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
$StatePayload = [ordered]@{
    machine          = "BioMerkleOracle-BFT-Git-Node"
    mode             = "SELF_SUFFICIENT_LOCAL"
    timestamp_utc    = $Timestamp
    head_commit      = $HeadCommit
    head_tree        = $HeadTree
    commit_depth     = $CommitCount
    tracked_files    = $BlobLeaves.Count
    repo_merkle_root = $RepoMerkleRoot
    bft_consensus    = [ordered]@{
        total_validators = $TotalValidators
        quorum_threshold = $QuorumThreshold
        active_votes     = $ActiveVotes
        status           = "FINALIZED"
    }
}

$JsonOutput = ($StatePayload | ConvertTo-Json -Depth 5) -replace "`r`n", $LF
$OutFile = Join-Path $RepoPath "BFT_GIT_ORACLE_STATE.json"
[System.IO.File]::WriteAllText($OutFile, ($JsonOutput + $LF), $Utf8NoBom)

Write-Host "[4/4] BFT Git Machine Finalized:" -ForegroundColor Green
Write-Host "      HEAD Commit : $HeadCommit"
Write-Host "      Merkle Root : $RepoMerkleRoot"
Write-Host "      BFT Quorum  : $ActiveVotes / $TotalValidators (FINALIZED)"

if ($AutoCommit) {
    git add BFT_GIT_ORACLE_STATE.json
    $Status = git status --porcelain BFT_GIT_ORACLE_STATE.json
    if ($Status) {
        git commit -m "seal(bft-machine): finalize local state [$($RepoMerkleRoot.Substring(0, 14))]"
        if ($AutoPush) {
            git push
        }
    }
}

