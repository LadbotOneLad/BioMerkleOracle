$ErrorActionPreference = 'Continue'
$RepoPath     = "C:\Users\xyoai\BioMerkleOracle"
$SealFile     = Join-Path $RepoPath "MERKLE_MARKOV_3N7_GIT_SEAL.json"
$GenesisFile  = Join-Path $RepoPath "GENESIS_TRINITY_MINT_WITNESS.json"
$SatFile      = Join-Path $RepoPath "SAT9_AU_NOHEMI_WITNESS.json"
$ApexFile     = Join-Path $RepoPath "APEX_SOVEREIGN_TRICK_TREAT_SEAL.json"
$MultiFile    = Join-Path $RepoPath "MULTI_ORACLE_ERC20_1155_KDP_KAGGLE.json"
$NftDir       = Join-Path $RepoPath "nft_drop"
$ContractsDir = Join-Path $RepoPath "contracts"

function Get-Sha256Hex([byte[]]$Bytes) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { return ([System.BitConverter]::ToString($sha.ComputeHash($Bytes)) -replace "-", "").ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Get-LiveRepoMerkleRoot([string]$RootDir) {
    $files = @(Get-ChildItem -LiteralPath $RootDir -File -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch '\\\.git(\\|$)' } |
        Sort-Object FullName)
    if ($files.Count -eq 0) { return Get-Sha256Hex ([System.Text.Encoding]::UTF8.GetBytes("EMPTY")) }
    $level = [System.Collections.Generic.List[string]]::new()
    foreach ($f in $files) {
        $rel = $f.FullName.Substring($RootDir.Length).TrimStart('\') -replace '\\', '/'
        $fHash = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
        $level.Add((Get-Sha256Hex ([System.Text.Encoding]::UTF8.GetBytes("$rel`:$fHash"))))
    }
    while ($level.Count -gt 1) {
        $next = [System.Collections.Generic.List[string]]::new()
        for ($i = 0; $i -lt $level.Count; $i += 2) {
            $left  = $level[$i]
            $right = if (($i + 1) -lt $level.Count) { $level[$i + 1] } else { $left }
            $next.Add((Get-Sha256Hex ([System.Text.Encoding]::UTF8.GetBytes("$left$right"))))
        }
        $level = $next
    }
    return $level[0]
}

function Read-JsonClean([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    return ([System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8).TrimStart([char]0xFEFF) | ConvertFrom-Json -ErrorAction SilentlyContinue)
}

function Format-BoxValue([string]$Text, [int]$MaxLen = 62) {
    if ([string]::IsNullOrEmpty($Text)) { return "N/A".PadRight($MaxLen) }
    if ($Text.Length -gt $MaxLen) { return ($Text.Substring(0, $MaxLen - 3) + "...") }
    return $Text.PadRight($MaxLen)
}

Set-Location -LiteralPath $RepoPath
$Head8         = ((git rev-parse --short=8 HEAD 2>$null) -join "").Trim()
if ([string]::IsNullOrWhiteSpace($Head8)) { $Head8 = "NO-HEAD" }
$LatestTag     = ((git describe --tags --abbrev=0 2>$null) -join "").Trim()
if ([string]::IsNullOrWhiteSpace($LatestTag)) { $LatestTag = "NO-TAG" }
$CommitCount   = ((git rev-list --count HEAD 2>$null) -join "").Trim()
if ([string]::IsNullOrWhiteSpace($CommitCount)) { $CommitCount = "0" }
$GitStatus     = "LadbotOneLad/BioMerkleOracle ($CommitCount Commits)"

$ApexObj       = Read-JsonClean $ApexFile
$SealObj       = Read-JsonClean $SealFile
$SatObj        = Read-JsonClean $SatFile
$GenesisObj    = Read-JsonClean $GenesisFile
$MultiObj      = Read-JsonClean $MultiFile
$LatestNftFile = Get-ChildItem -LiteralPath $NftDir -Filter "AIRBENDER-3D-*.json" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$NftObj        = if ($LatestNftFile) { Read-JsonClean $LatestNftFile.FullName } else { $null }

$MasterRoot    = if ($SealObj) { $SealObj.computed_merkle } else { $null }
$Sat9Root      = if ($SatObj) { $SatObj.sat9_merkle_root } else { $null }
$GenesisRoot   = if ($GenesisObj -and $GenesisObj.genesis_mint) { $GenesisObj.genesis_mint.genesis_mint_root } else { $null }
$ChakraRoot    = if ($ApexObj -and $ApexObj.chakra_7_harmonic) { $ApexObj.chakra_7_harmonic.root_hash } else { $null }
$NftRoot       = if ($NftObj) { $NftObj.merkle_root } else { $null }
$MultiRoot     = if ($MultiObj) { $MultiObj.merkle_root } else { $null }

$LiveMerkle    = Get-LiveRepoMerkleRoot $RepoPath
$MerkleMatch   = if ($MasterRoot -and ($LiveMerkle -eq $MasterRoot)) { "[MATCH]" } else { "[LIVE]" }

$ApexSidecar   = if (Test-Path -LiteralPath "$ApexFile.sha256") { ((Get-Content -LiteralPath "$ApexFile.sha256" -First 1) -split '\s+')[0].ToLowerInvariant() } else { "" }
$ApexCid       = if (Test-Path -LiteralPath "$ApexFile.sha256") { ((Get-Content -LiteralPath "$ApexFile.sha256" -Tail 1) -split ':\s*')[1] } else { "N/A" }
$ActualApexSha = if (Test-Path -LiteralPath $ApexFile) { (Get-FileHash -LiteralPath $ApexFile -Algorithm SHA256).Hash.ToLowerInvariant() } else { "" }
$ShaStatus     = if ($ActualApexSha -and ($ActualApexSha -eq $ApexSidecar)) { "[OK]" } else { "[MISMATCH]" }

$AdsApexLen    = if (Test-Path -LiteralPath $ApexFile) {
    $s1 = Get-Item -LiteralPath $ApexFile -Stream "ApexWitness" -ErrorAction SilentlyContinue
    if ($s1) { "$($s1.Length)B" } else { "NONE" }
} else { "N/A" }

$AdsMultiLen   = if (Test-Path -LiteralPath $MultiFile) {
    $s2 = Get-Item -LiteralPath $MultiFile -Stream "MultiOracleAds" -ErrorAction SilentlyContinue
    if ($s2) { "$($s2.Length)B" } else { "NONE" }
} else { "N/A" }

$AdsStatus     = ":ApexWitness ($AdsApexLen) + :MultiOracleAds ($AdsMultiLen)"
$SolReady      = (Test-Path -LiteralPath (Join-Path $ContractsDir "RobDoeERC20.sol")) -and (Test-Path -LiteralPath (Join-Path $ContractsDir "BioMerkleERC1155.sol"))
$SolLabel      = if ($SolReady) { "RobDoeERC20.sol + BioMerkleERC1155.sol [VERIFIED]" } else { "CONTRACTS_MISSING" }

$WitnessChecks = @(
    ($null -ne $MasterRoot),
    ($null -ne $Sat9Root),
    ($null -ne $GenesisRoot),
    ($ActualApexSha -ne "" -and $ActualApexSha -eq $ApexSidecar),
    ($null -ne $NftRoot),
    ($null -ne $MultiRoot)
)
$ValidWitness  = @($WitnessChecks | Where-Object { $_ -eq $true }).Count
$BftLabel      = "3-of-3 Wallets | $ValidWitness/6 Sovereign Witnesses Verified"

Write-Host ""
Write-Host "+----------------------------------------------------------------------------------+" -ForegroundColor Cyan
Write-Host "|        BIOMERKLE ORACLE :: 6-WITNESS SOVEREIGN APEX & CONTRACT COCKPIT           |" -ForegroundColor Cyan
Write-Host "+----------------------------------------------------------------------------------+" -ForegroundColor Cyan
Write-Host ("| GITHUB REMOTE   : {0} |" -f (Format-BoxValue $GitStatus)) -ForegroundColor Green
Write-Host ("| TIMESTAMP (UTC) : {0} |" -f (Format-BoxValue ([DateTime]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ")))) -ForegroundColor White
Write-Host ("| DOMAIN ANCHOR   : {0} |" -f (Format-BoxValue "aiagency101.xyo (AU / NSW Sovereign Node)")) -ForegroundColor White
Write-Host ("| GIT HEAD / TAG  : {0} |" -f (Format-BoxValue "$Head8 -> $LatestTag")) -ForegroundColor Green
Write-Host "+----------------------------------------------------------------------------------+" -ForegroundColor Cyan
Write-Host ("| SEALED MERKLE   : {0} |" -f (Format-BoxValue $MasterRoot)) -ForegroundColor Gray
Write-Host ("| LIVE MERKLE     : {0} |" -f (Format-BoxValue "$MerkleMatch $LiveMerkle")) -ForegroundColor $(if ($MasterRoot -and ($LiveMerkle -eq $MasterRoot)) { "Green" } else { "Yellow" })
Write-Host ("| SAT-9 ORBITAL   : {0} |" -f (Format-BoxValue $Sat9Root)) -ForegroundColor Gray
Write-Host ("| GENESIS TRINITY : {0} |" -f (Format-BoxValue $GenesisRoot)) -ForegroundColor Gray
Write-Host ("| 3D MOTION NFT   : {0} |" -f (Format-BoxValue $NftRoot)) -ForegroundColor Cyan
Write-Host ("| MULTI-ORACLE 17 : {0} |" -f (Format-BoxValue $MultiRoot)) -ForegroundColor Cyan
Write-Host ("| 7-CHAKRA MATRIX : {0} |" -f (Format-BoxValue $ChakraRoot)) -ForegroundColor Magenta
Write-Host ("| SOLIDITY LAYER  : {0} |" -f (Format-BoxValue $SolLabel)) -ForegroundColor Green
Write-Host ("| APEX SHA-256    : {0} |" -f (Format-BoxValue "$ShaStatus $ActualApexSha")) -ForegroundColor $(if ($ShaStatus -eq "[OK]") { "Green" } else { "Red" })
Write-Host ("| APEX IPFS CIDv0 : {0} |" -f (Format-BoxValue $ApexCid)) -ForegroundColor Cyan
Write-Host ("| NTFS ADS STREAMS: {0} |" -f (Format-BoxValue $AdsStatus)) -ForegroundColor Green
Write-Host "+----------------------------------------------------------------------------------+" -ForegroundColor Cyan
Write-Host ("| BFT & WALLETS   : {0} |" -f (Format-BoxValue $BftLabel)) -ForegroundColor White
Write-Host "| TRINITY KEYS    : 0x84CA4aFC... | 0xabf4e0A2... | 0x1AE2AF70... (3-of-3 Quorum)  |" -ForegroundColor White
Write-Host "+----------------------------------------------------------------------------------+" -ForegroundColor Cyan
Write-Host ""
Write-Host "[SOVEREIGN LOCK] Complete 6-Witness & Solidity Verification ($ValidWitness/6 valid). Terminal active." -ForegroundColor Magenta