#Requires -Version 7.0

<#
.SYNOPSIS
    ACL-based file/folder locking utility for Windows NTFS
.DESCRIPTION
    Lock and unlock files/folders using NTFS ACL permissions.
    No encryption - security relies on Windows permissions.
.PARAMETER Command
    Command to execute: lock, unlock, status, backup, restore
.PARAMETER Path
    Target file or directory path
.PARAMETER Recursive
    Apply operation recursively to directories
.PARAMETER DryRun
    Preview changes without applying them
.PARAMETER Force
    Skip confirmation prompts
.PARAMETER Verbose
    Enable verbose output
.PARAMETER Json
    Output results in JSON format
.PARAMETER Note
    Add a note/reason for the lock operation
.EXAMPLE
    acllock lock "C:\SecretFiles"
.EXAMPLE
    acllock unlock "C:\SecretFiles" -Force
.EXAMPLE
    acllock status "C:\SecretFiles" -Json
#>

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('lock', 'unlock', 'status', 'backup', 'restore', 'auth', 'tui', 'help', 'version')]
    [string]$Command,
    
    [Parameter(Position = 1)]
    [string]$Path,
    
    [switch]$Recursive,
    [switch]$DryRun,
    [switch]$Force,
    [switch]$Json,
    [string]$Note
)

# Script metadata
$script:Version = "1.1.0"
$script:ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path

# Load modules
. "$script:ScriptRoot\core\acl.ps1"
. "$script:ScriptRoot\core\validate.ps1"
. "$script:ScriptRoot\core\state.ps1"
. "$script:ScriptRoot\core\backup.ps1"
. "$script:ScriptRoot\core\logger.ps1"
. "$script:ScriptRoot\core\vault.ps1"

# Initialize logger
Initialize-Logger

# Help function
function Show-Help {
    $helpText = @"

  acllock v$script:Version - ACL-based File Locking for Windows
  
  USAGE:
    acllock <command> <path> [options]
    acllock tui                    Launch interactive TUI
  
  COMMANDS:
    lock <path>        Lock file/folder (deny access via ACL)
    unlock <path>      Unlock file/folder (restore access)
    status <path>      Check lock status
    backup <path>      Backup current ACL state
    restore <path>     Restore ACL from backup
    auth <action>      Manage optional password gate (status|enable|change|disable)
    tui                Launch interactive terminal UI
    help               Show this help message
    version            Show version information
  
  OPTIONS:
    -Recursive         Apply to all subdirectories
    -DryRun            Preview changes without applying
    -Force             Skip confirmation prompts
    -Json              Output in JSON format
    -Verbose           Enable detailed output
    -Note <text>       Add note/reason for lock
  
  EXAMPLES:
    acllock lock "C:\SecretFiles"
    acllock lock "C:\Data" -Recursive -Note "Project freeze"
    acllock unlock "C:\SecretFiles" -Force
    acllock status "C:\Data" -Json
    acllock backup "C:\Important" 
  
  EMERGENCY RECOVERY:
    If locked out, run as Administrator:
      takeown /f "<path>" /r /d y
      icacls "<path>" /reset /t
  
  NOTES:
    • Requires Administrator privileges for lock/unlock
    • Uses NTFS ACLs - no cryptographic encryption
    • Administrators can always recover access
    • Backups stored in .acllock folder next to target
  
"@
    Write-Output $helpText
}

# Show version
if ($Command -eq 'version') {
    Write-Output "acllock v$script:Version"
    exit 0
}

# Show help
if ($Command -eq 'help' -or !$Command) {
    Show-Help
    exit 0
}

# Launch TUI
if ($Command -eq 'tui') {
    . "$script:ScriptRoot\ui\tui.ps1"
    Start-TUI
    exit 0
}

# Handle auth command (does not require Path)
if ($Command -eq 'auth') {
    $authAction = if ($Path -in @('status','enable','disable','change')) { $Path } else { 'status' }
    Invoke-VaultAuthCommand -Action $authAction -Json:$Json
    exit 0
}

# Validate command requires path
if (!$Path) {
    Write-ColorOutput "Error: Path parameter is required for '$Command' command" -Color Red
    Write-ColorOutput "Usage: acllock $Command <path> [options]" -Color Yellow
    exit 1
}

# Resolve and validate path
$ResolvedPath = Resolve-TargetPath -Path $Path
if (!$ResolvedPath) {
    exit 1
}

# Check admin privileges for lock/unlock
if ($Command -in @('lock', 'unlock') -and !(Test-IsAdmin)) {
    Write-ColorOutput "Error: Administrator privileges required for lock/unlock operations" -Color Red
    Write-ColorOutput "Please run as Administrator" -Color Yellow
    exit 1
}

# Execute command
try {
    switch ($Command) {
        'lock' {
            if (-not $DryRun -and -not (Confirm-VaultAuth -Force:$Force)) { exit 1 }
            Invoke-Lock -Path $ResolvedPath -Recursive:$Recursive -DryRun:$DryRun -Force:$Force -Json:$Json -Note $Note
        }
        'unlock' {
            if (-not $DryRun -and -not (Confirm-VaultAuth -Force:$Force)) { exit 1 }
            Invoke-Unlock -Path $ResolvedPath -Recursive:$Recursive -DryRun:$DryRun -Force:$Force -Json:$Json
        }
        'status' {
            Invoke-Status -Path $ResolvedPath -Json:$Json
        }
        'backup' {
            Invoke-BackupACL -Path $ResolvedPath -Json:$Json
        }
        'restore' {
            Invoke-RestoreACL -Path $ResolvedPath -Force:$Force -Json:$Json
        }
    }
    exit 0
} catch {
    if ($Json) {
        @{
            success = $false
            error = $_.Exception.Message
        } | ConvertTo-Json
    } else {
        Write-ColorOutput "Error: $($_.Exception.Message)" -Color Red
    }
    exit 1
}


