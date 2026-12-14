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
    [string]$Owner    = "LadbotOneLad",
    [string]$RepoName = "BioMerkleOracle"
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

Set-Location $RepoPath
[Environment]::CurrentDirectory = $RepoPath
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

Write-Host "[1/3] Running Full Strict Git Object Database Audit (git fsck --full --strict)..." -ForegroundColor Cyan
$FsckOut = @(git fsck --full --strict 2>&1)
$FsckExit = $LASTEXITCODE
$FsckStatus = if ($FsckExit -eq 0) { "PASS_ZERO_CORRUPTION" } else { "WARN_OR_DANGLING" }

# 2. Walk Recursive Git DAG (Commits + Trees + Blobs) from HEAD
$CommitChain = @(git rev-list --reverse HEAD)
$TreeEntries = @(git ls-tree -r -t HEAD)

$BlobLeaves    = New-Object System.Collections.Generic.List[string]
$SubtreeLeaves = New-Object System.Collections.Generic.List[string]
$CommitLeaves  = New-Object System.Collections.Generic.List[string]

foreach ($c in $CommitChain) {
    $cTree = (git rev-parse "$c^{tree}").Trim()
    $CommitLeaves.Add("COMMIT:$c->TREE:$cTree")
}

foreach ($line in $TreeEntries) {
    if ($line -match '^(\d+)\s+(blob|tree)\s+([0-9a-f]{40})\t(.+)$') {
        $objType = $Matches[2]
        $objOid  = $Matches[3]
        $objPath = $Matches[4]
        if ($objType -eq "blob") {
            $BlobLeaves.Add("BLOB:$objPath`:$objOid")
        }
        else {
            $SubtreeLeaves.Add("TREE:$objPath`:$objOid")
        }
    }
}

$RecursiveBlobRoot   = "0x" + (Get-MerkleRoot -Leaves $BlobLeaves.ToArray())
$RecursiveTreeRoot   = "0x" + (Get-MerkleRoot -Leaves $SubtreeLeaves.ToArray())
$RecursiveCommitRoot = "0x" + (Get-MerkleRoot -Leaves $CommitLeaves.ToArray())

$RecursiveDagMasterSeal = "0x" + (Get-MerkleRoot -Leaves @(
    ($RecursiveCommitRoot -replace "^0x", ""),
    ($RecursiveTreeRoot   -replace "^0x", ""),
    ($RecursiveBlobRoot   -replace "^0x", ""),
    $FsckStatus
))

$HeadCommit = (git rev-parse HEAD).Trim()
$HeadTree   = (git rev-parse "HEAD^{tree}").Trim()

Write-Host "+================================================================================+" -ForegroundColor DarkCyan
Write-Host "|  RECURSIVE GIT FSCK & MERKLE DAG ROLL VERIFIER :: $Owner/$RepoName    |" -ForegroundColor Cyan
Write-Host "+================================================================================+" -ForegroundColor DarkCyan
Write-Host ("| Git fsck --full --strict : {0,-51} |" -f "$FsckStatus (Exit Code: $FsckExit)") -ForegroundColor Green
Write-Host ("| DAG Traversal Counts     : {0} Commits | {1} Subtrees | {2} Blobs              |" -f $CommitLeaves.Count, $SubtreeLeaves.Count, $BlobLeaves.Count) -ForegroundColor White
Write-Host ("| HEAD Commit OID          : {0,-51} |" -f $HeadCommit) -ForegroundColor Yellow
Write-Host ("| HEAD Root Tree OID       : {0,-51} |" -f $HeadTree) -ForegroundColor Cyan
Write-Host "+--------------------------------------------------------------------------------+" -ForegroundColor DarkCyan
Write-Host ("| RECURSIVE COMMIT ROOT    : {0} |" -f $RecursiveCommitRoot) -ForegroundColor Gray
Write-Host ("| RECURSIVE SUBTREE ROOT   : {0} |" -f $RecursiveTreeRoot) -ForegroundColor Magenta
Write-Host ("| RECURSIVE BLOB ROOT      : {0} |" -f $RecursiveBlobRoot) -ForegroundColor Yellow
Write-Host ("| FSCK RECURSIVE DAG SEAL  : {0} |" -f $RecursiveDagMasterSeal) -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor DarkCyan

$ProofPath = Join-Path $RepoPath "RECURSIVE_GIT_FSCK_PROOF.json"
$ProofObj = [ordered]@{
    protocol                = "Recursive-Git-FSCK-Merkle-DAG-Verifier-v1.0"
    timestamp_local         = (Get-Date).ToString("o")
    location_anchor         = "City of Parramatta Council, Sydney NSW (AEDT UTC+11)"
    git_fsck_status         = $FsckStatus
    git_fsck_exit_code      = $FsckExit
    head_commit_oid         = $HeadCommit
    head_tree_oid           = $HeadTree
    dag_counts              = [ordered]@{
        commits  = $CommitLeaves.Count
        subtrees = $SubtreeLeaves.Count
        blobs    = $BlobLeaves.Count
    }
    recursive_commit_root   = $RecursiveCommitRoot
    recursive_subtree_root  = $RecursiveTreeRoot
    recursive_blob_root     = $RecursiveBlobRoot
    recursive_dag_fsck_seal = $RecursiveDagMasterSeal
}

[System.IO.File]::WriteAllText($ProofPath, (($ProofObj | ConvertTo-Json -Depth 5) -replace "`r`n", "`n"), $Utf8NoBom)

git add Invoke-RecursiveGitFsckMerkle.ps1 RECURSIVE_GIT_FSCK_PROOF.json
git commit -m "verify(fsck-dag): recursive git fsck & Merkle roll [$($RecursiveDagMasterSeal.Substring(0, 14))]"
git push origin main
Write-Host "[+] Recursive Git fsck Proof sealed & pushed -> https://github.com" -ForegroundColor Green
