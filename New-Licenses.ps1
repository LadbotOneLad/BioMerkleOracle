param(
    [string]$RepoPath = "C:\Users\xyoai\BioMerkleOracle",
    [string]$CopyrightHolder = "BioMerkleOracle Contributors",
    [int]$Year = 2026
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Set-Location -LiteralPath $RepoPath
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$LF = [string][char]10

$MitText = @"
MIT License

Copyright (c) $Year $CopyrightHolder

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
"@ -replace "`r`n", $LF

[System.IO.File]::WriteAllText((Join-Path $RepoPath "LICENSE-MIT"), ($MitText + $LF), $Utf8NoBom)
Write-Host "[+] Created LICENSE-MIT" -ForegroundColor Green
