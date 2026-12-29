# Terminal UI main module

. "$PSScriptRoot\..\core\acl.ps1"
. "$PSScriptRoot\..\core\validate.ps1"
. "$PSScriptRoot\..\core\state.ps1"
. "$PSScriptRoot\..\core\backup.ps1"
. "$PSScriptRoot\..\core\logger.ps1"
. "$PSScriptRoot\..\core\vault.ps1"
. "$PSScriptRoot\draw.ps1"

function Start-TUI {
    Initialize-Logger
    Reset-AppState
    
    # Check admin privileges
    if (!(Test-IsAdmin)) {
        Clear-Screen
        Write-Host ""
        Write-ColorOutput "  ⚠ Administrator privileges required" -Color Red
        Write-Host ""
        Write-ColorOutput "  Please run as Administrator for lock/unlock operations." -Color Yellow
        Write-ColorOutput "  You can still check status without admin rights." -Color Gray
        Write-Host ""
        Read-KeyPress "Press any key to continue..."
    }
    
    while ($true) {
        $state = Get-AppState
        
        switch ($state.Screen) {
            "Menu" { Show-MainMenu }
            "LockFile" { Show-LockFile }
            "UnlockFile" { Show-UnlockFile }
            "LockFolder" { Show-LockFolder }
            "UnlockFolder" { Show-UnlockFolder }
            "Status" { Show-Status }
            "Backup" { Show-Backup }
            "Restore" { Show-Restore }
            "Auth" { Show-AuthSettings }
            "Help" { Show-Help }
            "Exit" { return }
        }
    }
}

function Show-MainMenu {
    $state = Get-AppState
    
    Draw-Menu -Title "ACL LOCK MANAGER" -Items @(
        @{ Key = "1"; Label = "Lock File" }
        @{ Key = "2"; Label = "Unlock File" }
        @{ Key = "3"; Label = "Lock Folder" }
        @{ Key = "4"; Label = "Unlock Folder" }
        @{ Key = "5"; Label = "Check Status" }
        @{ Key = "6"; Label = "Backup ACL" }
        @{ Key = "7"; Label = "Restore ACL" }
        @{ Key = "P"; Label = "Password Gate (Vault)"; Color = "Yellow" }
        @{ Key = "H"; Label = "Help & Emergency Recovery"; Color = "Cyan" }
        @{ Key = "Q"; Label = "Quit"; Color = "Red" }
    ) -Footer "Select an option..."
    
    Draw-Message -Message $state.Message -Type $state.MessageType
    Clear-Message
    
    Write-Host "  > " -NoNewline
    $choice = Read-Host
    
    switch ($choice.ToUpper()) {
        "1" { Set-AppState -Screen "LockFile" }
        "2" { Set-AppState -Screen "UnlockFile" }
        "3" { Set-AppState -Screen "LockFolder" }
        "4" { Set-AppState -Screen "UnlockFolder" }
        "5" { Set-AppState -Screen "Status" }
        "6" { Set-AppState -Screen "Backup" }
        "7" { Set-AppState -Screen "Restore" }
        "P" { Set-AppState -Screen "Auth" }
        "H" { Set-AppState -Screen "Help" }
        "Q" { Set-AppState -Screen "Exit" }
        default {
            Set-AppState -Message "Invalid option" -MessageType "Error"
        }
    }
}

function Show-LockFile {
    Clear-Screen
    Write-Host ""
    Write-ColorOutput "  🔒 LOCK FILE" -Color Cyan
    Write-Host ""
    
    $path = Read-PathInput "Enter file path to lock"
    
    if (!$path) {
        Set-AppState -Screen "Menu" -Message "Operation cancelled" -MessageType "Warning"
        return
    }
    
    $resolvedPath = Resolve-TargetPath -Path $path
    if (!$resolvedPath) {
        Read-KeyPress
        Set-AppState -Screen "Menu"
        return
    }
    
    Write-Host ""
    Write-ColorOutput "  Add a note (optional):" -Color Gray
    Write-Host "  " -NoNewline
    $note = Read-Host
    
    Write-Host ""
    Write-ColorOutput "  Creating backup and locking..." -Color Yellow
    
    try {
        $backupFile = Save-ACLBackup -Path $resolvedPath -Note $note
        Lock-PathACL -Path $resolvedPath
        
        Write-Host ""
        Write-Success "File locked successfully"
        Write-Info "Path: $resolvedPath"
        if ($note) {
            Write-Info "Note: $note"
        }
        
        Read-KeyPress
        Set-AppState -Screen "Menu" -Message "File locked successfully" -MessageType "Success"
        
    } catch {
        Write-Host ""
        Write-Error "Failed to lock file: $($_.Exception.Message)"
        Read-KeyPress
        Set-AppState -Screen "Menu" -Message "Lock failed" -MessageType "Error"
    }
}

function Show-UnlockFile {
    Clear-Screen
    Write-Host ""
    Write-ColorOutput "  🔓 UNLOCK FILE" -Color Cyan
    Write-Host ""
    
    $path = Read-PathInput "Enter file path to unlock"
    
    if (!$path) {
        Set-AppState -Screen "Menu" -Message "Operation cancelled" -MessageType "Warning"
        return
    }
    
    $resolvedPath = Resolve-TargetPath -Path $path
    if (!$resolvedPath) {
        Read-KeyPress
        Set-AppState -Screen "Menu"
        return
    }
    
    Write-Host ""
    Write-ColorOutput "  Unlocking..." -Color Yellow
    
    try {
        Unlock-PathACL -Path $resolvedPath
        
        Write-Host ""
        Write-Success "File unlocked successfully"
        Write-Info "Path: $resolvedPath"
        
        Read-KeyPress
        Set-AppState -Screen "Menu" -Message "File unlocked successfully" -MessageType "Success"
        
    } catch {
        Write-Host ""
        Write-Error "Failed to unlock file: $($_.Exception.Message)"
        Read-KeyPress
        Set-AppState -Screen "Menu" -Message "Unlock failed" -MessageType "Error"
    }
}

function Show-LockFolder {
    Clear-Screen
    Write-Host ""
    Write-ColorOutput "  🔒 LOCK FOLDER" -Color Cyan
    Write-Host ""
    
    $path = Read-PathInput "Enter folder path to lock"
    
    if (!$path) {
        Set-AppState -Screen "Menu" -Message "Operation cancelled" -MessageType "Warning"
        return
    }
    
    $resolvedPath = Resolve-TargetPath -Path $path
    if (!$resolvedPath) {
        Read-KeyPress
        Set-AppState -Screen "Menu"
        return
    }
    
    Write-Host ""
    Write-ColorOutput "  Add a note (optional):" -Color Gray
    Write-Host "  " -NoNewline
    $note = Read-Host
    
    Write-Host ""
    Write-ColorOutput "  Creating backup and locking..." -Color Yellow
    
    try {
        $backupFile = Save-ACLBackup -Path $resolvedPath -Note $note
        Lock-PathACL -Path $resolvedPath
        
        Write-Host ""
        Write-Success "Folder locked successfully"
        Write-Info "Path: $resolvedPath"
        if ($note) {
            Write-Info "Note: $note"
        }
        
        Read-KeyPress
        Set-AppState -Screen "Menu" -Message "Folder locked successfully" -MessageType "Success"
        
    } catch {
        Write-Host ""
        Write-Error "Failed to lock folder: $($_.Exception.Message)"
        Read-KeyPress
        Set-AppState -Screen "Menu" -Message "Lock failed" -MessageType "Error"
    }
}

function Show-UnlockFolder {
    Clear-Screen
    Write-Host ""
    Write-ColorOutput "  🔓 UNLOCK FOLDER" -Color Cyan
    Write-Host ""
    
    $path = Read-PathInput "Enter folder path to unlock"
    
    if (!$path) {
        Set-AppState -Screen "Menu" -Message "Operation cancelled" -MessageType "Warning"
        return
    }
    
    $resolvedPath = Resolve-TargetPath -Path $path
    if (!$resolvedPath) {
        Read-KeyPress
        Set-AppState -Screen "Menu"
        return
    }
    
    Write-Host ""
    Write-ColorOutput "  Unlocking..." -Color Yellow
    
    try {
        Unlock-PathACL -Path $resolvedPath
        
        Write-Host ""
        Write-Success "Folder unlocked successfully"
        Write-Info "Path: $resolvedPath"
        
        Read-KeyPress
        Set-AppState -Screen "Menu" -Message "Folder unlocked successfully" -MessageType "Success"
        
    } catch {
        Write-Host ""
        Write-Error "Failed to unlock folder: $($_.Exception.Message)"
        Read-KeyPress
        Set-AppState -Screen "Menu" -Message "Unlock failed" -MessageType "Error"
    }
}

function Show-Status {
    Clear-Screen
    Write-Host ""
    Write-ColorOutput "  🔍 CHECK STATUS" -Color Cyan
    Write-Host ""
    
    $path = Read-PathInput "Enter path to check"
    
    if (!$path) {
        Set-AppState -Screen "Menu" -Message "Operation cancelled" -MessageType "Warning"
        return
    }
    
    if (!(Test-Path $path)) {
        Write-Host ""
        Write-Error "Path does not exist: $path"
        Read-KeyPress
        Set-AppState -Screen "Menu"
        return
    }
    
    $resolvedPath = (Resolve-Path $path).Path
    
    Write-Host ""
    Invoke-Status -Path $resolvedPath
    
    Read-KeyPress
    Set-AppState -Screen "Menu"
}

function Show-AuthSettings {
    Clear-Screen
    Write-Host ""
    Write-ColorOutput "  🔐 PASSWORD GATE (WINDOWS CREDENTIAL MANAGER)" -Color Cyan
    Write-Host ""
    Invoke-VaultAuthCommand -Action status
    Write-Host ""
    Write-Host "  1. Enable Password Gate" -ForegroundColor Gray
    Write-Host "  2. Change Password" -ForegroundColor Gray
    Write-Host "  3. Disable Password Gate" -ForegroundColor Gray
    Write-Host "  B. Back to Main Menu" -ForegroundColor Gray
    Write-Host ""
    Write-Host "  > " -NoNewline
    $opt = Read-Host
    switch ($opt.ToUpper()) {
        "1" { Invoke-VaultAuthCommand -Action enable; Read-KeyPress }
        "2" { Invoke-VaultAuthCommand -Action change; Read-KeyPress }
        "3" { Invoke-VaultAuthCommand -Action disable; Read-KeyPress }
    }
    Set-AppState -Screen "Menu"
}

function Show-Backup {
    Clear-Screen
    Write-Host ""
    Write-ColorOutput "  💾 BACKUP ACL" -Color Cyan
    Write-Host ""
    
    $path = Read-PathInput "Enter path to backup"
    
    if (!$path) {
        Set-AppState -Screen "Menu" -Message "Operation cancelled" -MessageType "Warning"
        return
    }
    
    $resolvedPath = Resolve-TargetPath -Path $path
    if (!$resolvedPath) {
        Read-KeyPress
        Set-AppState -Screen "Menu"
        return
    }
    
    Write-Host ""
    Write-ColorOutput "  Creating backup..." -Color Yellow
    
    try {
        $backupFile = Save-ACLBackup -Path $resolvedPath
        
        Write-Host ""
        Write-Success "Backup created successfully"
        Write-Info "Path: $resolvedPath"
        Write-Info "Backup: $backupFile"
        
        Read-KeyPress
        Set-AppState -Screen "Menu" -Message "Backup created" -MessageType "Success"
        
    } catch {
        Write-Host ""
        Write-Error "Failed to create backup: $($_.Exception.Message)"
        Read-KeyPress
        Set-AppState -Screen "Menu" -Message "Backup failed" -MessageType "Error"
    }
}

function Show-Restore {
    Clear-Screen
    Write-Host ""
    Write-ColorOutput "  ♻ RESTORE ACL" -Color Cyan
    Write-Host ""
    
    $path = Read-PathInput "Enter path to restore"
    
    if (!$path) {
        Set-AppState -Screen "Menu" -Message "Operation cancelled" -MessageType "Warning"
        return
    }
    
    $resolvedPath = Resolve-TargetPath -Path $path
    if (!$resolvedPath) {
        Read-KeyPress
        Set-AppState -Screen "Menu"
        return
    }
    
    Write-Host ""
    Write-ColorOutput "  Restoring from backup..." -Color Yellow
    
    $result = Restore-ACLBackup -Path $resolvedPath -Force
    
    if ($result) {
        Read-KeyPress
        Set-AppState -Screen "Menu" -Message "ACL restored" -MessageType "Success"
    } else {
        Read-KeyPress
        Set-AppState -Screen "Menu" -Message "Restore failed" -MessageType "Error"
    }
}

function Show-Help {
    Clear-Screen
    Write-Host ""
    Write-ColorOutput "  📖 HELP & EMERGENCY RECOVERY" -Color Cyan
    Write-Host ""
    Write-Host ("  " + "─" * 60) -ForegroundColor DarkGray
    Write-Host ""
    
    Write-ColorOutput "  ABOUT ACLLOCK" -Color Yellow
    Write-Host ""
    Write-ColorOutput "  acllock uses Windows NTFS ACL permissions to lock files" -Color White
    Write-ColorOutput "  and folders. This is NOT encryption - it's permission-based" -Color White
    Write-ColorOutput "  access control." -Color White
    Write-Host ""
    
    Write-ColorOutput "  SECURITY MODEL" -Color Yellow
    Write-Host ""
    Write-ColorOutput "  • Administrators can always unlock" -Color Gray
    Write-ColorOutput "  • Backups are created automatically" -Color Gray
    Write-ColorOutput "  • Emergency recovery is always possible" -Color Gray
    Write-Host ""
    
    Write-ColorOutput "  EMERGENCY RECOVERY" -Color Red
    Write-Host ""
    Write-ColorOutput "  If you're locked out, run as Administrator:" -Color White
    Write-Host ""
    Write-ColorOutput "    takeown /f `"<path>`" /r /d y" -Color Cyan
    Write-ColorOutput "    icacls `"<path>`" /reset /t" -Color Cyan
    Write-Host ""
    
    Write-ColorOutput "  LOG FILE LOCATION" -Color Yellow
    Write-Host ""
    Write-ColorOutput "  $env:LOCALAPPDATA\acllock\acllock.log" -Color Gray
    Write-Host ""
    
    Write-Host ("  " + "─" * 60) -ForegroundColor DarkGray
    Write-Host ""
    
    Read-KeyPress
    Set-AppState -Screen "Menu"
}

function Show-AuthSettings {
    Clear-Screen
    Write-Host ""
    Write-ColorOutput "  🔐 PASSWORD GATE (WINDOWS CREDENTIAL MANAGER)" -Color Cyan
    Write-Host ""
    Invoke-VaultAuthCommand -Action status
    Write-Host ""
    Write-Host "  1. Enable Password Gate" -ForegroundColor Gray
    Write-Host "  2. Change Password" -ForegroundColor Gray
    Write-Host "  3. Disable Password Gate" -ForegroundColor Gray
    Write-Host "  B. Back to Main Menu" -ForegroundColor Gray
    Write-Host ""
    Write-Host "  > " -NoNewline
    $opt = Read-Host
    switch ($opt.ToUpper()) {
        "1" { Invoke-VaultAuthCommand -Action enable; Read-KeyPress }
        "2" { Invoke-VaultAuthCommand -Action change; Read-KeyPress }
        "3" { Invoke-VaultAuthCommand -Action disable; Read-KeyPress }
    }
    Set-AppState -Screen "Menu"
}
