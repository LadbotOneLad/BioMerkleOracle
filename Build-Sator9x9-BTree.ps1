#Requires -Version 5.1
$ErrorActionPreference = "Stop"

$Root      = (Get-Location).Path
$DataDir   = Join-Path $Root "oracle_data"
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
New-Item -ItemType Directory -Force -Path $DataDir | Out-Null

$SatorWords = @("SATOR", "AREPO", "TENET", "OPERA", "ROTAS")

function Get-Sha256Hex([string]$Text) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
        return ([System.BitConverter]::ToString($sha.ComputeHash($bytes))).Replace("-", "").ToLowerInvariant()
    } finally { $sha.Dispose() }
}

function Get-MerkleRoot([string[]]$Hashes) {
    if (-not $Hashes -or $Hashes.Count -eq 0) { return ("0" * 64) }
    $level = [string[]]$Hashes
    while ($level.Count -gt 1) {
        $next = New-Object System.Collections.Generic.List[string]
        for ($i = 0; $i -lt $level.Count; $i += 2) {
            $left  = $level[$i]
            $right = if ($i + 1 -lt $level.Count) { $level[$i + 1] } else { $level[$i] }
            $next.Add((Get-Sha256Hex "$left|$right"))
        }
        $level = $next.ToArray()
    }
    return $level[0]
}

$files = Get-ChildItem -Path $Root -Recurse -File | Where-Object {
    $_.FullName -notmatch '\\\.git\\' -and
    $_.Extension -ne '.sha256' -and
    $_.Extension -ne '.log' -and
    $_.Name -notin @('sator9x9_btree.json', 'sator9x9_markov.json')
} | Sort-Object FullName

$idx = 0
$leaves = foreach ($f in $files) {
    $rel   = $f.FullName.Substring($Root.Length).TrimStart('\','/').Replace('\','/')
    $hash  = (Get-FileHash -Path $f.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    $cell  = $idx % 81
    $row   = [int][math]::Floor($cell / 9)
    $col   = [int]($cell % 9)
    $word  = $SatorWords[($row + $col) % $SatorWords.Count]
    $idx++
    [pscustomobject]@{
        key        = $rel
        sha256     = $hash
        grid_9x9   = "R${row}C${col}"
        cell_81    = $cell
        sator_word = $word
    }
}

function New-BTreeNode([object[]]$Items, [int]$MaxKeys = 8) {
    if ($Items.Count -le $MaxKeys) {
        return [pscustomobject]@{
            is_leaf  = $true
            keys     = @($Items | ForEach-Object { $_.key })
            count    = $Items.Count
            children = @()
        }
    }
    $mid   = [math]::Floor($Items.Count / 2)
    $pivot = $Items[$mid].key
    $left  = New-BTreeNode -Items $Items[0..($mid - 1)] -MaxKeys $MaxKeys
    $right = New-BTreeNode -Items $Items[$mid..($Items.Count - 1)] -MaxKeys $MaxKeys
    return [pscustomobject]@{
        is_leaf  = $false
        keys     = @($pivot)
        count    = $Items.Count
        children = @($left, $right)
    }
}

$merkleRoot = Get-MerkleRoot ($leaves | ForEach-Object { $_.sha256 })
$btreeRoot  = New-BTreeNode -Items $leaves -MaxKeys 8

$doc = [pscustomobject]@{
    generated_utc = (Get-Date).ToUniversalTime().ToString("o")
    grid_dims     = "9x9"
    cell_modulus  = 81
    leaf_count    = $leaves.Count
    merkle_root   = $merkleRoot
    btree_root    = $btreeRoot
    leaves        = $leaves
}

$outPath = Join-Path $DataDir "sator9x9_btree.json"
$tmpPath = "$outPath.tmp"
[System.IO.File]::WriteAllText($tmpPath, ($doc | ConvertTo-Json -Depth 32), $Utf8NoBom)
Move-Item -Path $tmpPath -Destination $outPath -Force
$sideHash = (Get-FileHash -Path $outPath -Algorithm SHA256).Hash.ToLowerInvariant()
[System.IO.File]::WriteAllText("$outPath.sha256", "$sideHash  sator9x9_btree.json`n", $Utf8NoBom)

[pscustomobject]@{
    Leaves     = $leaves.Count
    MerkleRoot = $merkleRoot
    Output     = $outPath
}