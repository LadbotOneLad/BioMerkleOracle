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
    [string]$RepoPath          = "C:\Users\xyoai\BioMerkleOracle",
    [string]$GitHubOrg         = "LadbotOneLads",
    [string]$RepoName          = "BioMerkleOracle",
    [string]$BaseSeed3n7       = "0e0a311f57c8f26550642e9c70affc7da42f4572c8bce64e1353f556bed88011",
    [string]$Chon72Root        = "e9463c075fda528568b85564abf32ca56f5ef08c21f67e345f71c2a758d0799c",
    [string]$AlignedSeal72x14  = "a730caad0b3b0e17306cb8c65758f916e8019933b9f0d8f5abece88fe81c8b56",
    [string]$Wushu720Root      = "eb232443314b949c12a094adf015640c96a74099a9737127e7203b45bc0c6edd",
    [string]$Bft520Root        = "3b3042b8176add7e920cad20dfe22e7c83103334ada3154ba5be80e5c799ef44",
    [string]$EvmStorageRoot    = "3063cdedc7d09b4ca3f485f8395ee909db9ad9c725b5f83aa06df9115cfdbf9a",
    [string]$Xyo17SatRoot      = "ffa5c1661422f39cebbb20cdd9c1bd9b418bd7a0f9d66c27cbfbafa9d8a898aa",
    [string]$XyoTrinityPxSeal  = "bb82ff4a21cb660ffeed62725b9541bb0c048da374d871e32dfce601731f03c6"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

foreach ($dir in @("C:\Program Files\Git\cmd", "C:\Program Files (x86)\Git\cmd", "$env:LOCALAPPDATA\Programs\Git\cmd")) {
    if ((Test-Path (Join-Path $dir "git.exe")) -and ($env:PATH -notlike "*$dir*")) {
        $env:PATH = "$dir;$env:PATH"
    }
}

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

function Write-NativeGitObject {
    param([string]$GitDir, [string]$ObjectType, [byte[]]$ContentBytes)
    $headerBytes = [System.Text.Encoding]::ASCII.GetBytes("$ObjectType $($ContentBytes.Length)`0")
    $rawObject = New-Object byte[] ($headerBytes.Length + $ContentBytes.Length)
    [Buffer]::BlockCopy($headerBytes, 0, $rawObject, 0, $headerBytes.Length)
    [Buffer]::BlockCopy($ContentBytes, 0, $rawObject, $headerBytes.Length, $ContentBytes.Length)

    $sha1 = [System.Security.Cryptography.SHA1]::Create()
    try { $oid = ([System.BitConverter]::ToString($sha1.ComputeHash($rawObject)) -replace "-", "").ToLowerInvariant() }
    finally { $sha1.Dispose() }

    $objDir  = Join-Path $GitDir ("objects\" + $oid.Substring(0, 2))
    $objFile = Join-Path $objDir $oid.Substring(2)

    if (-not (Test-Path $objFile)) {
        if (-not (Test-Path $objDir)) { New-Item -ItemType Directory -Path $objDir -Force | Out-Null }
        $ms = New-Object System.IO.MemoryStream
        $ms.WriteByte(0x78); $ms.WriteByte(0x9C)
        $ds = New-Object System.IO.Compression.DeflateStream($ms, [System.IO.Compression.CompressionLevel]::Optimal, $true)
        $ds.Write($rawObject, 0, $rawObject.Length)
        $ds.Close()

        [uint32]$a = 1; [uint32]$b = 0
        foreach ($byte in $rawObject) { $a = ($a + $byte) % 65521; $b = ($b + $a) % 65521 }
        [uint32]$adler = ($b -shl 16) -bor $a
        $ms.WriteByte([byte](($adler -shr 24) -band 0xFF))
        $ms.WriteByte([byte](($adler -shr 16) -band 0xFF))
        $ms.WriteByte([byte](($adler -shr 8)  -band 0xFF))
        $ms.WriteByte([byte]($adler -band 0xFF))

        [System.IO.File]::WriteAllBytes($objFile, $ms.ToArray())
        $ms.Dispose()
    }
    return $oid
}

Set-Location $RepoPath
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# ==============================================================================
# 1. Compute 8-Leaf Balanced Genesis Mint Master Roothash
# ==============================================================================
$AllLeaves = @(
    $BaseSeed3n7,
    $Chon72Root,
    $AlignedSeal72x14,
    $Wushu720Root,
    $Bft520Root,
    $EvmStorageRoot,
    $Xyo17SatRoot,
    $XyoTrinityPxSeal
)

$GenesisMintRootHash = Get-MerkleRoot -Leaves $AllLeaves

# ==============================================================================
# 2. Write On-Chain ERC-721 Genesis Root Contract (BioMerkleGenesisRoot.sol)
# ==============================================================================
$SolContract = @"
// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity ^0.8.24;

/// @title BioMerkleGenesisRoot ($GitHubOrg / $RepoName)
/// @notice Immutable 8-Leaf Merkle DAG Genesis Mint Roothash (#0001)
contract BioMerkleGenesisRoot {
    string public constant name = "BioMerkleOracle Genesis Root";
    string public constant symbol = "BMGR";
    uint256 public constant TOKEN_ID = 1;

    bytes32 public constant LEAF_0_BASE_SEED_3N7      = 0x$BaseSeed3n7;
    bytes32 public constant LEAF_1_CHON72_ROOTHASH    = 0x$Chon72Root;
    bytes32 public constant LEAF_2_ALIGNED_72X14      = 0x$AlignedSeal72x14;
    bytes32 public constant LEAF_3_WUSHU_720_ROOT     = 0x$Wushu720Root;
    bytes32 public constant LEAF_4_BFT_520_ROOT       = 0x$Bft520Root;
    bytes32 public constant LEAF_5_EVM256_STATE_ROOT  = 0x$EvmStorageRoot;
    bytes32 public constant LEAF_6_XYO_17SAT_ROOT     = 0x$Xyo17SatRoot;
    bytes32 public constant LEAF_7_XYO_TRINITY_PX     = 0x$XyoTrinityPxSeal;

    bytes32 public constant GENESIS_MINT_ROOTHASH     = 0x$GenesisMintRootHash;

    mapping(uint256 => address) private _owners;
    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event GenesisRootMinted(uint256 indexed tokenId, bytes32 indexed genesisMintRoothash, address indexed minter);

    constructor() {
        _owners[TOKEN_ID] = msg.sender;
        emit Transfer(address(0), msg.sender, TOKEN_ID);
        emit GenesisRootMinted(TOKEN_ID, GENESIS_MINT_ROOTHASH, msg.sender);
    }

    function ownerOf(uint256 tokenId) external view returns (address) {
        address owner = _owners[tokenId];
        require(owner != address(0), "Nonexistent token");
        return owner;
    }
}
"@ -replace "`r`n", "`n"

[System.IO.File]::WriteAllText((Join-Path $RepoPath "BioMerkleGenesisRoot.sol"), $SolContract, $Utf8NoBom)

# ==============================================================================
# 3. Write GENESIS_MINT_ROOTHASH.json Certificate
# ==============================================================================
$GenesisCert = [ordered]@{
    collection             = "$GitHubOrg / $RepoName - Genesis Root Mint #0001"
    minted_utc             = (Get-Date).ToUniversalTime().ToString("o")
    license                = "MIT OR Apache-2.0"
    genesis_mint_roothash  = "0x$GenesisMintRootHash"
    merkle_tree_leaves_8   = [ordered]@{
        leaf_0_base_seed_3n7     = "0x$BaseSeed3n7"
        leaf_1_chon72_roothash   = "0x$Chon72Root"
        leaf_2_aligned_72x14     = "0x$AlignedSeal72x14"
        leaf_3_wushu_720_root    = "0x$Wushu720Root"
        leaf_4_bft_520_root      = "0x$Bft520Root"
        leaf_5_evm256_state_root = "0x$EvmStorageRoot"
        leaf_6_xyo_17sat_root    = "0x$Xyo17SatRoot"
        leaf_7_xyo_trinity_px    = "0x$XyoTrinityPxSeal"
    }
}
$CertPath = Join-Path $RepoPath "GENESIS_MINT_ROOTHASH.json"
[System.IO.File]::WriteAllText($CertPath, (($GenesisCert | ConvertTo-Json -Depth 5) -replace "`r`n", "`n"), $Utf8NoBom)

# ==============================================================================
# 4. Seal into Native .git Merkle DAG (Blob -> Tree -> Commit) & Tag refs/tags/v1.0.0-genesis
# ==============================================================================
$GitDir = Join-Path $RepoPath ".git"
if (-not (Test-Path $GitDir)) {
    New-Item -ItemType Directory -Path (Join-Path $GitDir "objects") -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $GitDir "refs\heads") -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $GitDir "refs\tags") -Force | Out-Null
    Set-Content -Path (Join-Path $GitDir "HEAD") -Value "ref: refs/heads/main" -Encoding ASCII
}
if (-not (Test-Path (Join-Path $GitDir "refs\tags"))) {
    New-Item -ItemType Directory -Path (Join-Path $GitDir "refs\tags") -Force | Out-Null
}

$MainRef = Join-Path $GitDir "refs\heads\main"
$ParentOid = if (Test-Path $MainRef) { (Get-Content $MainRef -Raw).Trim() } else { "" }

$RepoFiles = @(Get-ChildItem -Path $RepoPath -File | Sort-Object Name)
$TreeStream = New-Object System.IO.MemoryStream
foreach ($f in $RepoFiles) {
    $blobOid = Write-NativeGitObject -GitDir $GitDir -ObjectType "blob" -ContentBytes ([System.IO.File]::ReadAllBytes($f.FullName))
    $hdr = [System.Text.Encoding]::UTF8.GetBytes("100644 $($f.Name)`0")
    $TreeStream.Write($hdr, 0, $hdr.Length)
    for ($i = 0; $i -lt 40; $i += 2) { $TreeStream.WriteByte([Convert]::ToByte($blobOid.Substring($i, 2), 16)) }
}
$TreeOid = Write-NativeGitObject -GitDir $GitDir -ObjectType "tree" -ContentBytes $TreeStream.ToArray()
$TreeStream.Dispose()

$UnixTs = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$ParentLine = if ($ParentOid) { "parent $ParentOid`n" } else { "" }
$CommitMsg = @"
tree $TreeOid
${ParentLine}author $GitHubOrg <oracle@biomerkle.local> $UnixTs +1100
committer $GitHubOrg <oracle@biomerkle.local> $UnixTs +1100

genesis(mint): 8-Leaf Merkle DAG Root [0x$($GenesisMintRootHash.Substring(0, 12))]
Genesis-Mint-Roothash: 0x$GenesisMintRootHash
XYO-17Sat-Pixel-Seal: 0x$XyoTrinityPxSeal
EVM256-Storage-Root: 0x$EvmStorageRoot
Chon72-14Chakra-Seal: 0x$AlignedSeal72x14
Wushu720-BFT520-Roots: 0x$Wushu720Root / 0x$Bft520Root
"@ -replace "rn", "`n"
$CommitOid = Write-NativeGitObject -GitDir $GitDir -ObjectType "commit" -ContentBytes ([System.Text.Encoding]::UTF8.GetBytes($CommitMsg))
Set-Content -Path $MainRef -Value $CommitOid -Encoding ASCII
Set-Content -Path (Join-Path $GitDir "refs\tags\v1.0.0-genesis") -Value $CommitOid -Encoding ASCII
Write-Host "+================================================================================+" -ForegroundColor DarkCyan
Write-Host "|  GENESIS ROOT MINT #0001 :: 8-LEAF MERKLE DAG SEALED (LADBOTONELADS)           |" -ForegroundColor Cyan
Write-Host "+================================================================================+" -ForegroundColor DarkCyan
Write-Host ("| GENESIS MINT ROOTHASH : 0x{0} |" -f $GenesisMintRootHash) -ForegroundColor Green
Write-Host ("| GIT MERKLE TREE OID   : {0}                           |" -f $TreeOid) -ForegroundColor Cyan
Write-Host ("| GIT MERKLE COMMIT OID : {0}                           |" -f $CommitOid) -ForegroundColor Yellow
Write-Host ("| GIT RELEASE TAG       : v1.0.0-genesis -> {0}...                  |" -f $CommitOid.Substring(0, 16)) -ForegroundColor Magenta
Write-Host "+================================================================================+" -ForegroundColor DarkCyan

# Push if git.exe is present and remote is reachable

$GitExe = Get-Command git -ErrorAction SilentlyContinue
if ($GitExe) {
$RemoteUrl = "github.com"
if (@(git remote) -notcontains "origin") { git remote add origin $RemoteUrl }
git reset --mixed HEAD | Out-Null
git push -u origin main --tags
Write-Host "[+] Pushed main + v1.0.0-genesis tag to $RemoteUrl" -ForegroundColor Green
}
else {
Write-Host "[+] Local .git Merkle DAG & tag v1.0.0-genesis sealed on disk (install Git for Windows to run 'git push -u origin main --tags')." -ForegroundColor Cyan
}

