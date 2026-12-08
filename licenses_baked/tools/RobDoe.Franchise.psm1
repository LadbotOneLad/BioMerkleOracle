#Requires -Version 5.1
<#
.SYNOPSIS
    RobDoe.Franchise - Franchise Compliance & Sovereign Ledger Module
.DESCRIPTION
    Defines the RobDoe Franchise operational class structure, compliance rules,
    and ledger hooks compatible with PowerShell 5.1.
#>

class FranchiseNode {
    [string]$Entity
    [string]$Framework
    [int]$CoolingOffDays
    [datetime]$Timestamp

    FranchiseNode([string]$entityName, [string]$frameworkName) {
        $this.Entity = $entityName
        $this.Framework = $frameworkName
        $this.CoolingOffDays = 14
        $this.Timestamp = (Get-Date)
    }

    [string] GetStatus() {
        return "[$($this.Timestamp.ToString('yyyy-MM-dd HH:mm:ss'))] Franchise Node active for $($this.Entity) under $($this.Framework)."
    }
}

function New-RobDoeFranchise {
    [CmdletBinding()]
    param(
        [string]$Entity = "RobDoe.Inc PTY TLD",
        [string]$Framework = "AU-Franchising-Code"
    )
    return [FranchiseNode]::new($Entity, $Framework)
}
