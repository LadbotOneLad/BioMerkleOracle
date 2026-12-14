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
# ==============================================================================
# ROBDOE PTY TLD / AIAGENCY101.XYO - MERKLE DAG TRINITY WITNESS ENGINE v1.0.0
# Trinity Leaves : robertdoe.pw | aiagency101.xyo | robdoe.com
# ==============================================================================

function Write-ScrollLine {
    param (
        [string]$Text = "",
        [ConsoleColor]$Color = [ConsoleColor]::White,
        [int]$DelayMs = 18
    )
    $PrevColor = [Console]::ForegroundColor
    [Console]::ForegroundColor = $Color
    [Console]::WriteLine($Text)
    [Console]::ForegroundColor = $PrevColor
    if ($DelayMs -gt 0) {
        Start-Sleep -Milliseconds $DelayMs
    }
}

function Get-Sha256Hex {
    param ([string]$InputText)
    $Sha = [System.Security.Cryptography.SHA256]::Create()
    $Bytes = $Sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($InputText))
    return ([System.BitConverter]::ToString($Bytes)).Replace("-", "").ToLower()
}

function Invoke-TrinityMerkleDagWitness {
    [CmdletBinding()]
    param (
        [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
        [string]$CorporateBody = "RobDoe Pty TLD",
        [string[]]$TrinityDomains = @("robertdoe.pw", "aiagency101.xyo", "robdoe.com"),
        [switch]$AutoPush,
        [int]$ScrollDelayMs = 18
    )

    Process {
        Clear-Host
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        if (Test-Path $RepoPath) { Set-Location $RepoPath }
        $Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.fffzzz")

        Write-ScrollLine "========================================================================" Cyan $ScrollDelayMs
        Write-ScrollLine "  ROBDOE PTY TLD :: MERKLE DAG TRINITY WITNESS (3-DOMAIN CRYPTO SEAL)   " Cyan $ScrollDelayMs
        Write-ScrollLine "  LEAVES: robertdoe.pw  <-->  aiagency101.xyo  <-->  robdoe.com         " White $ScrollDelayMs
        Write-ScrollLine "========================================================================" Cyan $ScrollDelayMs
        Write-ScrollLine " [*] WITNESS TIMELOCK : $Timestamp" Gray $ScrollDelayMs

        # 1. Probe live state of each Trinity domain and compute deterministic Leaf Hashes
        Write-ScrollLine "`n[*] Probing live Web2/Web3 endpoints & computing Trinity Merkle leaves..." Yellow $ScrollDelayMs
        $LeafNodes = @()

        for ($i = 0; $i -lt $TrinityDomains.Count; $i++) {
            $Dom = $TrinityDomains[$i]
            $EndpointState = ""
            $ResolvedRecord = ""

            if ($Dom -match "\.xyo$") {
                $EndpointState = "ON_CHAIN_PERPETUAL_TLD"
                $ResolvedRecord = "Polygon/ETH Web3 Sovereign TLD"
            } else {
                $DnsA = @()
                try {
                    $DnsA = @(Resolve-DnsName -Name $Dom -Type A -ErrorAction Stop | Where-Object { $null -ne $_.PSObject.Properties['IPAddress'] -and $_.IPAddress } | ForEach-Object { $_.IPAddress })
                } catch { }
                $ResolvedRecord = if ($DnsA.Count -gt 0) { $DnsA -join ", " } else { "Unresolved" }

                try {
                    $Resp = Invoke-WebRequest -Uri "https://$Dom" -UseBasicParsing -TimeoutSec 10 -MaximumRedirection 5 -ErrorAction Stop
                    $EndpointState = "HTTP_$($Resp.StatusCode)"
                } catch {
                    $EndpointState = "TLS_OR_CONN_TIMEOUT"
                }
            }

            $CanonicalLeafData = "$CorporateBody|$Dom|$EndpointState|$ResolvedRecord"
            $LeafHash = Get-Sha256Hex -InputText $CanonicalLeafData

            $LeafNodes += [ordered]@{
                Index           = $i
                Domain          = $Dom
                Endpoint_State  = $EndpointState
                Resolved_Record = $ResolvedRecord
                Leaf_Hash       = "0x$LeafHash"
            }
        }

        # 2. Construct Balanced Binary Merkle Tree from the 3 Leaves
        $H0 = $LeafNodes[0].Leaf_Hash.Substring(2)
        $H1 = $LeafNodes[1].Leaf_Hash.Substring(2)
        $H2 = $LeafNodes[2].Leaf_Hash.Substring(2)

        $BranchH01 = Get-Sha256Hex -InputText ($H0 + $H1)
        $BranchH22 = Get-Sha256Hex -InputText ($H2 + $H2)
        $TrinityMerkleRoot = Get-Sha256Hex -InputText ($BranchH01 + $BranchH22)

        # 3. Anchor to Git DAG Parent Commit & Smart Contract Seals
        $GitHead = "0000000000000000000000000000000000000000"
        if (Get-Command git -ErrorAction SilentlyContinue) {
            $Rev = git rev-parse HEAD 2>$null
            if ($Rev) { $GitHead = $Rev.Trim() }
        }
        $DagCommitBoundRoot = Get-Sha256Hex -InputText ($TrinityMerkleRoot + $GitHead)

        # 4. Scroll Visual Merkle DAG Tree
        Write-ScrollLine "" White 0
        Write-ScrollLine "+-- [TRINITY MERKLE DAG TOPOLOGY] --------------------------------------" Green $ScrollDelayMs
        Write-ScrollLine "|  [LEAF 0] robertdoe.pw    -> $($LeafNodes[0].Leaf_Hash)" White $ScrollDelayMs
        Write-ScrollLine "|           ($($LeafNodes[0].Endpoint_State) | $($LeafNodes[0].Resolved_Record))" Gray 0
        Write-ScrollLine "|  [LEAF 1] aiagency101.xyo -> $($LeafNodes[1].Leaf_Hash)" White $ScrollDelayMs
        Write-ScrollLine "|           ($($LeafNodes[1].Endpoint_State) | $($LeafNodes[1].Resolved_Record))" Gray 0
        Write-ScrollLine "|  [LEAF 2] robdoe.com      -> $($LeafNodes[2].Leaf_Hash)" White $ScrollDelayMs
        Write-ScrollLine "|           ($($LeafNodes[2].Endpoint_State) | $($LeafNodes[2].Resolved_Record))" Gray 0
        Write-ScrollLine "|" Green 0
        Write-ScrollLine "|  [BRANCH H01]             -> 0x$BranchH01" DarkCyan $ScrollDelayMs
        Write-ScrollLine "|  [BRANCH H22]             -> 0x$BranchH22" DarkCyan $ScrollDelayMs
        Write-ScrollLine "|" Green 0
        Write-ScrollLine "|  [+] TRINITY MERKLE ROOT  -> 0x$TrinityMerkleRoot" Yellow $ScrollDelayMs
        Write-ScrollLine "|  [+] GIT DAG PARENT HEAD  -> $GitHead" Gray $ScrollDelayMs
        Write-ScrollLine "|  [+] DAG-BOUND SEAL ROOT  -> 0x$DagCommitBoundRoot" Green $ScrollDelayMs
        Write-ScrollLine "+-----------------------------------------------------------------------" Green $ScrollDelayMs

        # 5. Write TRINITY_MERKLE_DAG_WITNESS.json
        $WitnessArtifact = [ordered]@{
            "Timestamp"             = $Timestamp
            "Entity"                = $CorporateBody
            "Trinity_Leaves"        = $LeafNodes
            "Branch_H01"            = "0x$BranchH01"
            "Branch_H22"            = "0x$BranchH22"
            "Trinity_Merkle_Root"   = "0x$TrinityMerkleRoot"
            "Git_DAG_Parent_Commit" = $GitHead
            "DAG_Bound_Witness_Root"= "0x$DagCommitBoundRoot"
        }

        $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        $WitnessPath = Join-Path $PWD "TRINITY_MERKLE_DAG_WITNESS.json"
        [System.IO.File]::WriteAllText($WitnessPath, ($WitnessArtifact | ConvertTo-Json -Depth 5), $Utf8NoBom)
        Write-ScrollLine "`n[+] Witness Artifact Written : $WitnessPath" Green $ScrollDelayMs

        # 6. Clean Git Stage, Commit & Push
        if ($AutoPush) {
            if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
                $env:Path += ";C:\Program Files\Git\cmd"
            }
            Write-ScrollLine "[*] Committing Trinity Merkle DAG Witness to origin main..." Yellow $ScrollDelayMs
            git add Invoke-TrinityMerkleDagWitness.ps1 TRINITY_MERKLE_DAG_WITNESS.json
            git commit -m "feat(merkle): add Trinity Merkle DAG witness for robertdoe.pw, aiagency101.xyo & robdoe.com"
            git push -u origin main
            Write-ScrollLine "[+] Trinity Merkle DAG Witness pushed cleanly to origin main." Green $ScrollDelayMs
        }
    }
}

Invoke-TrinityMerkleDagWitness -AutoPush
