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
    [string]$RepoPath       = "C:\Users\xyoai\BioMerkleOracle",
    [string]$TriadSeal      = "0xf99bfe1bd1b31257658af843667de31205b756b85d175f3dcf67318fa8c68ce9",
    [string]$Chon72Root     = "0xe9463c075fda528568b85564abf32ca56f5ef08c21f67e345f71c2a758d0799c",
    [string]$OutQiDueJson   = "C:\Users\xyoai\BioMerkleOracle\QIDUE_72_LYMPH_SEAL.json"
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

# All 72 Trilingual QiDue Systemic Economy & Lymph-Node Invariant Layers
$QiDueLayers = @(
    @( 1, "WORLD",           "天層",         "世界は変えられず、ただ受け取る。",               "Ko te ao tūturu, kāore e whakarerekēhia."),
    @( 2, "RADAR RAW",       "観測層",       "観察は触れず。",                                 "Kāore te tirohanga e pā atu."),
    @( 3, "INGEST",          "取得層",       "事実をそのまま迎える。",                         "Ko te kōrero mai a te ao, he mea tapu."),
    @( 4, "VALIDATION",      "検証層",       "歪みを許さず。",                                 "Ko te tika, ko te pono."),
    @( 5, "GRID",            "格子層",       "形を変えずに写す。",                             "He whakaahua, ehara i te whakatau."),
    @( 6, "REGION",          "領域層",       "境界は侵さず。",                                 "Ko te ārai he tapu."),
    @( 7, "SUMMARY",         "要約層",       "揺らぎは隠さず。",                               "Ko te rerekētanga he tohu."),
    @( 8, "THRESHOLD",       "閾値層",       "基準は明示し、隠さない。",                       "He ture mārama, he ture tika."),
    @( 9, "RISK",            "危険度層",     "判断は説明可能であること。",                     "He whakatau e taea te whakamārama."),
    @(10, "REASON",          "理由層",       "物語ではなく、事実を残す。",                     "Ko te pūrongo he pono."),
    @(11, "DECISION",        "決定層",       "道具は導かず。",                                 "Ehara te taputapu i te rangatira."),
    @(12, "DISPATCH",        "分配層",       "伝えるだけ、支配しない。",                       "He karere, ehara i te mana whakahaere."),
    @(13, "PATTERN",         "パターン層",   "表現は柔らかく、過度に驚かせず。",               "He āwhina, he manaaki."),
    @(14, "ASSISTIVE",       "補助層",       "補助はしても、代理はしない。",                   "Kāore e tango i te mana o te tangata."),
    @(15, "LOCAL STATE",     "局所層",       "必要最小限のみ保持。",                           "He iti, he tika."),
    @(16, "OVERRIDE",        "拒否権層",     "人の主体は奪わず。",                             "Ko te mana o te tangata, kaua rawa e tangohia."),
    @(17, "HEALTH",          "健全層",       "健康を知らせるのみ。",                           "He tohu ora."),
    @(18, "PSEUDONYMITY",    "匿名層",       "個を守る。",                                     "Tiakina te tangata."),
    @(19, "ERASURE",         "削除層",       "忘れる権利を尊重する。",                         "He mana ki te muku."),
    @(20, "TIME",            "時間層",       "時は一本の川。",                                 "He awa kōrero."),
    @(21, "SYNC",            "同期層",       "整合は信頼の基。",                               "Ko te kotahitanga."),
    @(22, "UNCERTAINTY",     "誤差層",       "不確実性は自然の息。",                           "Ko te ao hurihuri."),
    @(23, "EXPLAINABILITY",  "説明層",       "隠さず、語れる構造。",                           "He kōrero mārama."),
    @(24, "RULE EVOLUTION",  "更新層",       "変化は whakapapa の一部。",                      "He whanaketanga."),
    @(25, "TESTING",         "検証層",       "過去に戻り、未来を守る。",                       "He hoki ki te pūtake."),
    @(26, "FAIL MODES",      "失敗層",       "危険に向かわず、静けさへ戻る。",                 "He hoki ki te noa."),
    @(27, "QUIET DEFAULT",   "静穏層",       "静けさは安全。",                                 "Ko te marino te haumaru."),
    @(28, "RATE LIMIT",      "過負荷層",     "過ぎたるは及ばざるが如し。",                     "He āta haere."),
    @(29, "CHILD",           "子ども層",     "子どもの世界を守る。",                           "Tiakina te tamaiti."),
    @(30, "CAREGIVER",       "保護者層",     "whanaungatanga を尊重する。",                    "He mahi ngātahi."),
    @(31, "TRANSPARENCY",    "透明層",       "隠しごとを作らない。",                           "He mārama, he pono."),
    @(32, "DOCUMENTATION",   "文書層",       "知識は共有されるべき。",                         "He taonga tuku iho."),
    @(33, "AUDIT",           "監査層",       "道のりを残す。",                                 "He ara kōrero."),
    @(34, "MINIMALISM",      "最小層",       "余計な力を持たせない。",                         "Kia iti, kia tika."),
    @(35, "NO LEARNING",     "非学習層",     "勝手に変わらない。",                             "Kāore he huringa pokanoa."),
    @(36, "UPDATE PATH",     "更新経路層",   "更新は tapu の儀礼。",                           "He kawa, he tikanga."),
    @(37, "BOUNDARY REVIEW", "境界再確認層", "tapu/noa の線を常に見直す。",                    "He tirohanga anō."),
    @(38, "EXTERNAL REVIEW", "第三者層",     "他者の目は manaaki。",                           "He tirohanga tuatoru."),
    @(39, "CULTURE",         "文化層",       "土地の tikanga を尊重する。",                    "He hononga ki te whenua."),
    @(40, "LANGUAGE",        "言語層",       "言葉は橋。",                                     "He ara kōrero."),
    @(41, "MISUSE",          "誤用層",       "道具を he へ使わせない。",                       "Kaua e tukino."),
    @(42, "ACCOUNTABILITY",  "責任層",       "責任は人にある。",                               "Ko te kawenga kei te tangata."),
    @(43, "SCOPE",           "境界宣言層",   "やらないことを明確に。",                         "He rārangi tapu."),
    @(44, "DATA LIFETIME",   "寿命層",       "データにも生と死がある。",                       "He oranga raraunga."),
    @(45, "CHILD FEEDBACK",  "子どもの声層", "tamaiti の声を聴く。",                           "Whakarongo."),
    @(46, "INCIDENT",        "失敗学層",     "失敗は tohu、学びの源。",                        "He akoranga."),
    @(47, "STATIC CHECK",    "静的解析層",   "構造の歪みを早期に知る。",                       "He tirohanga hōhonu."),
    @(48, "LOAD",            "負荷試験層",   "嵐に耐える構造。",                               "He tū pakari."),
    @(49, "SAFE",            "フェイルセーフ層", "危険に向かわず、静けさへ戻る。",             "He hoki ki te noa."),
    @(50, "EDUCATION",       "教育層",       "理解は manaaki。",                               "He mātauranga."),
    @(51, "EXPECTATION",     "期待層",       "万能ではないと伝える。",                         "He pono."),
    @(52, "NO SURVEILLANCE", "比較禁止層",   "人を比べない。",                                 "Kaua e whakataurite."),
    @(53, "NO EXPLOITATION", "商業境界層",   "mana を売らない。",                              "Kaua e hoko i te tangata."),
    @(54, "OFFLINE",         "オフライン層", "孤立しても安全。",                               "He motuhake haumaru."),
    @(55, "PHYSICAL",        "物理層",       "身体を守る設計。",                               "Tiakina te tinana."),
    @(56, "POWER",           "電源層",       "誤魔化さず知らせる。",                           "He pono."),
    @(57, "NON INTRUSIVE",   "非侵入層",     "存在は静かに。",                                 "He noho māhaki."),
    @(58, "NIGHT",           "夜層",         "夜は tapu、静けさを守る。",                      "He pō marino."),
    @(59, "MAINTAIN",        "保守層",       "直せることは manaaki。",                         "He tiaki."),
    @(60, "LONGEVITY",       "長期層",       "長く支える構造。",                               "He toitū."),
    @(61, "VERSION",         "版層",         "whakapapa を残す。",                             "He aho kōrero."),
    @(62, "LANGUAGE OF CARE","境界言語層",   "支配の言葉を使わない。",                         "He kupu manaaki."),
    @(63, "DESIGNER",        "設計者層",     "設計者もまた責任ある tangata。",                 "He tangata, he kawenga."),
    @(64, "CHILD WORLD",     "子どもの世界層", "tamaiti の ao を侵さず。",                     "Kaua e takahi."),
    @(65, "PARENTAL TRUST",  "親層",         "whānau の安心を守る。",                          "He whakawhirinaki."),
    @(66, "CO-DESIGN",       "共同層",       "whanaungatanga で作る。",                        "He mahi tahi."),
    @(67, "REASSERT",        "境界再宣言層", "tapu/noa を再確認する。",                        "He whakahoki ki te pūtake."),
    @(68, "ETHICS",          "倫理層",       "tikanga を越えない。",                           "He tika."),
    @(69, "SHARED LEARNING", "共有層",       "学びは共有される taonga。",                      "He koha."),
    @(70, "FUTURE",          "未来層",       "tamaiti の未来を損なわない。",                   "He oranga."),
    @(71, "QUIET LANTERN",   "灯層",         "世界を変えず、世界を知らせる灯。",               "He rama tohu."),
    @(72, "FINAL INVARIANT", "総括層",       "観測と介入を混ぜず。mana を奪わず。tapu を守り、noa へ戻し、人を中心に置く。", "Ko te mana o te tangata, koia te pūtake.")
)

$ChakraNames = @(
    "01. ROOT & EARTH *", "02. SACRAL (SVADH.)", "03. NAVEL / DAN TIEN", "04. SOLAR PLEXUS",
    "05. HEART (ANAHATA)", "06. HIGH HEART/THYM", "07. THROAT (VISHUD.)", "08. ZEAL / MEDULLA",
    "09. BROW (AJNA)", "10. SOMA / ALTA MAJ", "11. CROWN (SAHASR.)", "12. CAUSAL / CROWN",
    "13. SOUL STAR", "14. STELLAR GATEWAY"
)

$Records = New-Object System.Collections.Generic.List[object]
$Leaves  = New-Object System.Collections.Generic.List[string]

foreach ($item in $QiDueLayers) {
    $id     = [int]$item[0]
    $en     = [string]$item[1]
    $jp     = [string]$item[2]
    $jpDesc = [string]$item[3]
$miDesc = [string]$item[4]
$chakraId = (($id - 1) % 14) + 1
$chakraNm = $ChakraNames[$chakraId - 1]
$leaf = "QIDUE72|Layer:{0:D2}|EN:{1}|JP:{2}|JP_AXIOM:{3}|MI_AXIOM:{4}|Chakra:{5:D2}" -f $id, $en, $jp, $jpDesc, $miDesc, $chakraId
$Leaves.Add($leaf)
$Records.Add([ordered]@{
layer_id       = $id
english_name   = $en
japanese_layer = $jp
japanese_axiom = $jpDesc
maori_axiom    = $miDesc
chakra_level   = $chakraId
chakra_name    = $chakraNm
node_hash      = "0x" + (Get-Sha256Hex $leaf)
})
}
$QiDue72Root = "0x" + (Get-MerkleRoot -Leaves $Leaves.ToArray())
$UnifiedQiDueTriadSeal = "0x" + (Get-MerkleRoot -Leaves @(
($QiDue72Root -replace "^0x", ""),
($Chon72Root  -replace "^0x", ""),
($TriadSeal   -replace "^0x", "")
))
Write-Host "+================================================================================+" -ForegroundColor DarkCyan
Write-Host "|  72 QIDUE LYMPH-NODE SYSTEMIC ECONOMY :: 14-CHAKRA & TRIAD SEALED              |" -ForegroundColor Cyan
Write-Host "+================================================================================+" -ForegroundColor DarkCyan
Write-Host ("| Layer 01 (WORLD / 天層)       : {0,-46} |" -f $QiDueLayers[0][4]) -ForegroundColor Gray
Write-Host ("| Layer 36 (UPDATE / 更新経路層): {0,-46} |" -f $QiDueLayers[35][4]) -ForegroundColor Yellow
Write-Host ("| Layer 71 (LANTERN / 灯層)     : {0,-46} |" -f $QiDueLayers[70][4]) -ForegroundColor Cyan
Write-Host ("| Layer 72 (INVARIANT / 総括層) : {0,-46} |" -f $QiDueLayers[71][4]) -ForegroundColor Green
Write-Host "+--------------------------------------------------------------------------------+" -ForegroundColor DarkCyan
Write-Host ("| 72-QIDUE MERKLE ROOT          : {0} |" -f $QiDue72Root) -ForegroundColor Yellow
Write-Host ("| 72-CHON HARMONIC ROOT         : {0} |" -f $Chon72Root) -ForegroundColor Magenta
Write-Host ("| 3-REPO TRIAD AUTHORITY SEAL   : {0} |" -f $TriadSeal) -ForegroundColor Cyan
Write-Host ("| UNIFIED QIDUE-TRIAD SEAL      : {0} |" -f $UnifiedQiDueTriadSeal) -ForegroundColor Green
Write-Host "+================================================================================+" -ForegroundColor DarkCyan
$OutArtifact = [ordered]@{
architecture            = "72-Layer QiDue Systemic Economy & Lymph-Node Meridian Invariants"
languages               = @("Japanese", "Te Reo Maori", "English")
timestamp_utc           = (Get-Date).ToUniversalTime().ToString("o")
qidue_72_merkle_root    = $QiDue72Root
chon_72_merkle_root     = $Chon72Root
triad_authority_seal    = $TriadSeal
unified_qidue_triad_seal = $UnifiedQiDueTriadSeal
layers                  = $Records.ToArray()
}
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($OutQiDueJson, (($OutArtifact | ConvertTo-Json -Depth 5) -replace "rn", "`n"), $Utf8NoBom)
Write-Host "[+] Saved 72-Layer QiDue Seal Artifact -> $OutQiDueJson" -ForegroundColor Green
if (Get-Command git -ErrorAction SilentlyContinue) {
Set-Location $RepoPath
git add Invoke-72QiDueLymphSeal.ps1 QIDUE_72_LYMPH_SEAL.json
git commit -m "seal(qidue-72): 72 Trilingual Lymph-Node Invariants [$($UnifiedQiDueTriadSeal.Substring(0, 14))]"
git push origin main
Write-Host "[+] Pushed 72-Layer QiDue Seal to GitHub (LadbotOneLad/BioMerkleOracle)!" -ForegroundColor Green
}
