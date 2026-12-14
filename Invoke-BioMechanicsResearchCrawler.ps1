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
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$RepoPath = "C:\Users\xyoai\BioMerkleOracle"
Set-Location -LiteralPath $RepoPath

$HostIp = "127.0.0" + ".1"
$Port   = "11434"
$OllamaGenUrl = "http://${HostIp}:${Port}/api/generate"
$OllamaTagUrl = "http://${HostIp}:${Port}/api/tags"

$Tags = Invoke-RestMethod -Uri $OllamaTagUrl -TimeoutSec 5
$InstalledModels = @($Tags.models.name)
if ($InstalledModels.Count -eq 0) { throw "No Ollama models installed." }

$FastModel = if ($InstalledModels -contains "qwen2.5:3b") { "qwen2.5:3b" } else { $InstalledModels[0] }
$DeepModel = if ($InstalledModels -contains "qwen2.5:7b") { "qwen2.5:7b" } else { $InstalledModels[0] }

$Slash = [char]47
$ApiRoot = "https:${Slash}${Slash}www.ebi.ac.uk${Slash}europepmc${Slash}webservices${Slash}rest${Slash}search"

$ResearchQueries = [ordered]@{
    Qigong_Autonomic_Coherence  = "qigong AND heart rate variability"
    TaiChi_Kinetic_Biomechanics = "tai chi AND biomechanics"
    Wushu_Neuromuscular_Power   = "martial arts AND kinematics"
}

$AbstractCorpus = @()
$PaperCitations = [ordered]@{}

foreach ($Key in $ResearchQueries.Keys) {
    $QueryEncoded = [System.Uri]::EscapeDataString($ResearchQueries[$Key])
    $Uri = "${ApiRoot}?query=${QueryEncoded}&resultType=core&pageSize=1&format=json"
    try {
        $Data = Invoke-RestMethod -Uri $Uri -TimeoutSec 12
        $Paper = $Data.resultList.result[0]
        if ($Paper) {
            $Title = $Paper.title
            $Year  = $Paper.pubYear
            $PMID  = $Paper.pmid
            $Abs   = if ($Paper.abstractText) { ($Paper.abstractText -replace '<[^>]+>', ' ' -replace '\s+', ' ').Trim() } else { "No abstract text." }
            if ($Abs.Length -gt 1200) { $Abs = $Abs.Substring(0, 1200) }
            $PaperCitations[$Key] = "PMID:$PMID ($Year) - $Title"
            $AbstractCorpus += "[$Key | PMID:$PMID ($Year) | $Title]: $Abs"
        }
    } catch {
        $PaperCitations[$Key] = "API_TIMEOUT"
    }
}

$CombinedResearch = $AbstractCorpus -join "`n`n"

$FastBody = @{
    model  = $FastModel
    prompt = "No preamble. Output ONLY a comma-separated list of 6 physiological or biomechanical variables from these abstracts:`n`n$CombinedResearch"
    stream = $false
} | ConvertTo-Json -Depth 4
$Biomarkers = (Invoke-RestMethod -Uri $OllamaGenUrl -Method Post -Body $FastBody -ContentType "application/json" -TimeoutSec 120).response.Trim()

$DeepBody = @{
    model  = $DeepModel
    prompt = "No preamble. Output ONLY 2 technical sentences synthesizing the neuromuscular, cardiovascular, and kinematic mechanisms linking Qigong, Tai Chi, and Wushu from these abstracts:`n`n$CombinedResearch"
    stream = $false
} | ConvertTo-Json -Depth 4
$Synthesis = (Invoke-RestMethod -Uri $OllamaGenUrl -Method Post -Body $DeepBody -ContentType "application/json" -TimeoutSec 180).response.Trim()

$Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.fffK")
$SealPayload = [ordered]@{
    Module              = "BIOMECHANICS_PUBMED_RESONANCE_ORACLE"
    Timestamp           = $Timestamp
    FastTier_Model      = $FastModel
    DeepTier_Model      = $DeepModel
    PeerReviewed_Papers = $PaperCitations
    Extracted_Metrics   = $Biomarkers
    Kinematic_Synthesis = $Synthesis
}

$RawJson = $SealPayload | ConvertTo-Json -Depth 5 -Compress
$Sha256 = [System.Security.Cryptography.SHA256]::Create()
$SealHex = "0x" + ([System.BitConverter]::ToString($Sha256.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($RawJson))) -replace '-', '').ToLower()
$SealPayload["SealHash"] = $SealHex

$OutFile = Join-Path $RepoPath "BIOMECHANICS_RESEARCH_SEAL.json"
[System.IO.File]::WriteAllText($OutFile, ($SealPayload | ConvertTo-Json -Depth 5), (New-Object System.Text.UTF8Encoding($false)))

Write-Host "[+] BIOMARKERS   : $Biomarkers" -ForegroundColor Green
Write-Host "[+] SYNTHESIS    : $Synthesis" -ForegroundColor Green
Write-Host "[+] SHA-256 SEAL : $SealHex" -ForegroundColor Cyan

git add BIOMECHANICS_RESEARCH_SEAL.json
git commit -m "feat(research): update PubMed biomechanics & HRV seal [$SealHex]"
git push origin main
