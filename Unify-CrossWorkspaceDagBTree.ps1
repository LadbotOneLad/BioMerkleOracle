# ============================================================================
# ROBDOE // Identity Lattice Decode Conduit — Complete E14 Sovereign Engine
# Pre-Document -> Fieldspace -> Lattice -> Symbolic -> Operator
# ----------------------------------------------------------------------------
# Core Processing Grid Dimensions:
# # Node
# # Wallet
# # Atmosphere
# # Operator
# # Drift
# ============================================================================

# Interactive runtime replacement for script parameter blocks
$Seal = "ROBDOE_E14_CORE_v1"  # L9 — Operator seal / symbolic tag

Clear-Host

# Target thread-safe collection memory cache for tracking global matrix states
$global:UnifiedFieldState = [System.Collections.Concurrent.ConcurrentDictionary[string, object]]::new()

# ============================================================================
# Universal Path Allocation (Guarantees zero permission blocks globally)
# ============================================================================
$UserDocs     = [System.Environment]::GetFolderPath([System.Environment+SpecialFolder]::MyDocuments)
$LedgerPath   = Join-Path $UserDocs "RobDoe\Ledger"
$WitnessPath  = Join-Path $UserDocs "RobDoe\Witness"

if (-not (Test-Path $LedgerPath))  { New-Item -ItemType Directory -Path $LedgerPath  | Out-Null }
if (-not (Test-Path $WitnessPath)) { New-Item -ItemType Directory -Path $WitnessPath | Out-Null }

$LedgerFile   = Join-Path $LedgerPath  "Execution_Ledger.csv"
$WitnessFile  = Join-Path $WitnessPath "Execution_Ledger_Witness.csv"

# Establish absolute schemas using strict Unicode UTF-16 byte formatting
$Header = "Timestamp,NodeID,WalletID,SHA1028x8201AHS_Fingerprint,Prev_SHA256,PulseClass,OperatorSeal,EvalRating,RawPayload"
if (-not (Test-Path $LedgerFile))  { Set-Content -Path $LedgerFile  -Value $Header -Encoding Unicode }
if (-not (Test-Path $WitnessFile)) { Set-Content -Path $WitnessFile -Value $Header -Encoding Unicode }

# ============================================================================
#  SHA1028×8201 AHS — Extended Iteration Core
# ============================================================================
function Get-SHA1028x8201AHS {
    param([Parameter(Mandatory = $true)][string]$Input)

    $encoding = [System.Text.Encoding]::Unicode
    $sha      = [System.Security.Cryptography.SHA256]::Create()

    $initLabel = $encoding.GetBytes("AHS-INIT-ATMOS-E14")
    $msgBytes  = $encoding.GetBytes($Input)
   
    $Buffer = New-Object byte[] ($initLabel.Length + $msgBytes.Length)
    [System.Buffer]::BlockCopy($initLabel, 0, $Buffer, 0, $initLabel.Length)
    [System.Buffer]::BlockCopy($msgBytes, 0, $Buffer, $initLabel.Length, $msgBytes.Length)
    $state     = $sha.ComputeHash($Buffer)

    $iterLabel = $encoding.GetBytes("COMP-E14-8201")
    for ($i = 1; $i -le 8201; $i++) {
        $ctr   = [System.BitConverter]::GetBytes([uint32]$i)
        $LoopBuffer = New-Object byte[] ($state.Length + $ctr.Length + $iterLabel.Length)
        [System.Buffer]::BlockCopy($state, 0, $LoopBuffer, 0, $state.Length)
        [System.Buffer]::BlockCopy($ctr, 0, $LoopBuffer, $state.Length, $ctr.Length)
        [System.Buffer]::BlockCopy($iterLabel, 0, $LoopBuffer, ($state.Length + $ctr.Length), $iterLabel.Length)
        $state = $sha.ComputeHash($LoopBuffer)
    }

    $allBytes = New-Object System.Collections.Generic.List[byte]
    for ($j = 0; $j -lt 5; $j++) {
        $ctrJ  = [System.BitConverter]::GetBytes([uint32]$j)
        $BlockBuffer = New-Object byte[] ($state.Length + $ctrJ.Length)
        [System.Buffer]::BlockCopy($state, 0, $BlockBuffer, 0, $state.Length)
        [System.Buffer]::BlockCopy($ctrJ, 0, $BlockBuffer, $state.Length, $ctrJ.Length)
        $block = $sha.ComputeHash($BlockBuffer)
        $allBytes.AddRange($block)
    }

    $hex = -join ($allBytes | ForEach-Object { $_.ToString("X2") })
    return $hex.Substring(0, 257)
}

# ============================================================================
# Dynamic Port Resolver
# ============================================================================
$SystemSocket = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, 0)
$SystemSocket.Start()
$AssignedPort = (($SystemSocket.LocalEndpoint).Port)
$SystemSocket.Stop()

# ============================================================================
# L2 — Fieldspace_Map
# ============================================================================
function Convert-Fieldspace {
    param([Parameter(Mandatory=$true)]$Frame)
    [PSCustomObject]@{
        WitnessTime = [string]$Frame."1"
        NodeRoot    = [string]$Frame."2"."1"
        CoherenceK  = [string]$Frame."2"."2"
        Position    = [string]($Frame."3" -join ", ")
    }
}

# ============================================================================
# L3/L6/L10 — Identity_Lattice, Merkle Spine, & Molecular Matrix
# ============================================================================
function Attach-LatticeIdentity {
    param(
        [Parameter(Mandatory=$true)]$Decoded,
        [Parameter(Mandatory=$true)][double]$GlobalOmega,
        [string]$OperatorSeal
    )
   
    $ExecutionTimer = [System.Diagnostics.Stopwatch]::StartNew()
   
    # Explicit Network Infrastructure Bindings
    $NodeId    = "E14_" + $env:COMPUTERNAME
    $WalletId  = "0x1ae2af702063d304f8ebac2153c91d79c62e381c"
    $DeploymentDomain = "robdoe.com"
    $Timestamp = $Decoded.WitnessTime

    # Molecular Profiling Layer
    $NitrogenPct = 78.084
    $OxygenPct   = 20.946
   
    # Simulating gas variation states (Carbon and Hydrogen parts-per-million)
    $CarbonD02Ppm = [Math]::Round((420.0 + (Get-Random -Min -50 -Max 50) / 10), 2)
    $HydrogenPpm  = [Math]::Round((0.55 + (Get-Random -Min -5 -Max 5) / 100), 4)
   
    $PayloadString = "ROBDOE_E14_ATOM_TICK|Domain:{0}|Node:{1}|Wallet:{2}|Time:{3}|N2:{4}%|O2:{5}%|CO2:{6}ppm|H2:{7}ppm|Seal:{8}" -f `
        $DeploymentDomain, $NodeId, $WalletId, $Timestamp, $NitrogenPct, $OxygenPct, $CarbonD02Ppm, $HydrogenPpm, $OperatorSeal

    # Compute 1028-bit AHS Signature over the complete string structure
    $Fingerprint = Get-SHA1028x8201AHS -Input $PayloadString

    # L6 — Previous Hash Chaining (Merkle Spine Lookup Fixed Array Element)
    $PrevHash = "INITIAL_GENESIS_BLOCK"
    if (Test-Path $LedgerFile) {
        $LastLine = Get-Content $LedgerFile -Encoding Unicode | Select-Object -Last 1
        if ($LastLine -and $LastLine -notmatch "^Timestamp") {
            $Parts = $LastLine.Split(',')
            if ($Parts.Count -ge 4) {
                $PrevHash = $Parts[3].Trim('"')
            }
        }
    }

    # L10 — PulseClass Extraction based on Carbon Density thresholds
    if     ($CarbonD02Ppm -gt 423.0) { $PulseClass = "E14_ELEV_CARBON" }
    elseif ($CarbonD02Ppm -lt 417.0) { $PulseClass = "E14_LOW_CARBON"  }
    else                             { $PulseClass = "E14_COMP_STABLE" }

    $kValue = [double]($Decoded.CoherenceK -replace 'K=','')
    $LocalDrift = [Math]::Round((1.0000 - $kValue), 4)
    $UnifiedDriftDelta = [Math]::Round(($LocalDrift - $GlobalOmega), 4)

    $ExecutionTimer.Stop()
    $ByteVelocity = [System.Text.Encoding]::Unicode.GetBytes($PayloadString).Length
    $EvalRating = if ($ByteVelocity -gt 250 -and $LocalDrift -le 0.0010) { "MATRIX_E14_OPTIMAL" } else { "MATRIX_STANDARD" }

    [PSCustomObject]@{
        Timestamp                  = $Timestamp
        NodeID                     = $NodeId
        WalletID                   = $WalletId
        SHA1028x8201AHS_Fingerprint= $Fingerprint
        Prev_SHA256                = $PrevHash
        PulseClass                 = $PulseClass
        OperatorSeal               = $OperatorSeal
        EvalRating                 = $EvalRating
        RawPayload                 = $PayloadString
        GlobalUnifiedDrift         = "Ω-Delta: $UnifiedDriftDelta"
        LatencyMs                  = [Math]::Round($ExecutionTimer.Elapsed.TotalMilliseconds, 3)
    }
}

# ============================================================================
# L1 — RawFrame_Ingest Adaptive Network Socket Node
# ============================================================================
$Listener = New-Object System.Net.HttpListener
$Listener.Prefixes.Add("http://localhost:$AssignedPort/telemetry/")

try {
    $Listener.Start()
    Write-Host "============================================================================" -ForegroundColor Cyan
    Write-Host " [ROBDOE Atmospheric Core Active] E14 Mapping Engine Online" -ForegroundColor Green
    Write-Host " Chronology Spine Initialised | Native 1028-bit Extended Gas Parameters" -ForegroundColor Yellow
    Write-Host " Ingress Port Open on Socket: $AssignedPort" -ForegroundColor Magenta
    Write-Host "============================================================================" -ForegroundColor Cyan
} catch {
    Write-Host " Failed to initialize the matrix socket: $_" -ForegroundColor Red
    Exit
}

while ($Listener.IsListening) {
    try {
        $Context = $Listener.GetContext()
        $Request = $Context.Request
       
        if ($Request.HasEntityBody) {
            $Reader = New-Object System.IO.StreamReader($Request.InputStream)
            $RawJson = $Reader.ReadToEnd()
           
            $ParsedData = ConvertFrom-Json -InputObject $RawJson
            $RawStream = if ($ParsedData -is [array]) { $ParsedData } else { @($ParsedData) }
            $EnumerableInput = [System.Collections.Generic.IEnumerable[object]]$RawStream

            $LocalDrifts = [System.Collections.Generic.List[double]]::new()
            foreach ($Frame in $RawStream) {
                $k = [double](([string]$Frame."2"."2") -replace 'K=','')
                $LocalDrifts.Add([Math]::Round((1.0000 - $k), 4))
            }
            $GlobalOmega = 0.0

if ($LocalDrifts.Count -gt 0) {
foreach ($d in $LocalDrifts) { $GlobalOmega += $d }
$GlobalOmega = [Math]::Round(($GlobalOmega / $LocalDrifts.Count), 4)
}
# ============================================================================
# L4 — SymbolicDecode (Multi-Line Safe Parallel Execution Array)
# ============================================================================
$ParallelOptions = [System.Linq.ParallelEnumerable]
$Symbolic = $ParallelOptions::AsParallel($EnumerableInput).Select([Func[object, object]]{
param($Frame)
try {
$decodedData = Convert-Fieldspace -Frame $Frame
# Enforce strict multi-line thread safety bounds during disk actions
[System.Threading.Monitor]::Enter($LedgerFile)
try {
$latticeData = Attach-LatticeIdentity -Decoded $decodedData -GlobalOmega $GlobalOmega -OperatorSeal $Seal
return $latticeData
}
finally {
[System.Threading.Monitor]::Exit($LedgerFile)
}
}
catch {
return $null
}
}) | ForEach-Object { $_ } | Where-Object { $null -ne $_ }
# ============================================================================
# L5/L7/L8 — Output & Commit Routing
# ============================================================================
foreach ($Record in $Symbolic) {
$LedgerRow = '"{0}","{1}","{2}","{3}","{4}","{5}","{6}","{7}","{8}"' -f `
$Record.Timestamp,
$Record.NodeID,
$Record.WalletID,
$Record.SHA1028x8201AHS_Fingerprint,
$Record.Prev_SHA256,
$Record.PulseClass,
$Record.OperatorSeal,
$Record.EvalRating,
$Record.RawPayload
Add-Content -Path $LedgerFile -Value $LedgerRow -Encoding Unicode
Add-Content -Path $WitnessFile -Value $LedgerRow -Encoding Unicode
Write-Host "`n============================================================================" -ForegroundColor Cyan
Write-Host " [E14 MOLECULAR CONDUIT BLOCK LOCKED]" -ForegroundColor Green
Write-Host " Core Identifier : $($Record.NodeID)" -ForegroundColor Cyan
Write-Host " Wallet Anchor : $($Record.WalletID)" -ForegroundColor Yellow
Write-Host " AHS Fingerprint : $($Record.SHA1028x8201AHS_Fingerprint)" -ForegroundColor Magenta
Write-Host " Previous Chain : $($Record.Prev_SHA256)" -ForegroundColor DarkCyan
Write-Host " Composition State: $($Record.PulseClass) ($($Record.GlobalUnifiedDrift))" -ForegroundColor DarkYellow
Write-Host " Gas Alignment : $($Record.EvalRating) (Latency: $($Record.LatencyMs) ms)" -ForegroundColor LightGreen
Write-Host " Operator Seal : $($Record.OperatorSeal)" -ForegroundColor DarkGreen
Write-Host "============================================================================" -ForegroundColor Cyan
# ====================================================================
#  GOOGLE WITNESS COUPLING LAYER
# ====================================================================
$ManifestFile = Join-Path $LedgerPath "ROBDOE_VERIFICATION_MANIFEST.txt"
$ManifestContent = @"
ROBDOE SYSTEM IDENTITY MANIFEST // GOOGLE AS WITNESS DATA STREAM
[CONDUIT IDENTITY REGISTER ACTIVE]
TIMESTAMP : $($Record.Timestamp)
NODE ID : $($Record.NodeID)
WALLET ANCHOR : $($Record.WalletID)
SEAL CODE : $($Record.OperatorSeal)
STATUS CLASS : $($Record.PulseClass)
[CRYPTOGRAPHIC PROOF VECTOR]
1028-BIT SHA1028x8201AHS SHIELDED KEY:
$($Record.SHA1028x8201AHS_Fingerprint)
PREVIOUS CHAIN ANCHOR:
$($Record.Prev_SHA256)
[RAW PAYLOAD STRING SUBSTRATE]
$($Record.RawPayload)
AUTHENTICITY DETERMINISTIC FIELD VERIFIED // RUNTIME SPEED: $($Record.LatencyMs) ms
"@
Set-Content -Path $ManifestFile -Value $ManifestContent -Encoding Unicode
Write-Host " [WITNESS MATRIX MANIFEST GENERATED] -> $ManifestFile" -ForegroundColor Yellow
}
$Response = $Context.Response
$Buffer = [System.Text.Encoding]::Unicode.GetBytes("Molecular Core Synchronised.`n")
$Response.ContentLength64 = $Buffer.Length
$Response.OutputStream.Write($Buffer, 0, $Buffer.Length)
$Response.Close()
}
} catch {
Write-Host " Core validation stream anomaly: $_" -ForegroundColor Red
}
}

