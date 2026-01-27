# ACL locking core module

function Get-LockStatus {
    param([string]$Path)
    
    Write-Debug "Checking lock status for: $Path"
    
    try {
        $output = icacls $Path 2>&1
        
        if ($LASTEXITCODE -ne 0) {
            Write-Debug "icacls failed with exit code: $LASTEXITCODE"
            return @{
                IsLocked = $false
                CanAccess = $false
                Error = "Unable to read ACL"
            }
        }
        
        # Check for deny rules
        $hasDeny = $output | Select-String -Pattern ".*DENY.*Everyone.*" -Quiet
        
        # Check if we can access
        $canAccess = $true
        if (Test-Path $Path -PathType Leaf) {
            try {
                $null = Get-Content $Path -TotalCount 1 -ErrorAction Stop
            } catch {
                $canAccess = $false
            }
        } else {
            try {
                $null = Get-ChildItem $Path -ErrorAction Stop
            } catch {
                $canAccess = $false
            }
        }
        
        return @{
            IsLocked = $hasDeny
            CanAccess = $canAccess
            DenyRules = ($output | Select-String -Pattern ".*DENY.*")
        }
        
    } catch {
        Write-Debug "Error checking status: $($_.Exception.Message)"
        return @{
            IsLocked = $false
            CanAccess = $false
            Error = $_.Exception.Message
        }
    }
}

function Lock-PathACL {
    param(
        [string]$Path,
        [switch]$DryRun
    )
    
    Write-Debug "Locking: $Path"
    
    if ($DryRun) {
        Write-DryRun "Would remove inheritance from: $Path"
        Write-DryRun "Would grant Administrators full control"
        Write-DryRun "Would deny Everyone access"
        return $true
    }
    
    try {
        # Step 1: Remove inheritance
        Write-Debug "Removing inheritance..."
        $output = icacls $Path /inheritance:r 2>&1
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to remove inheritance: $output"
        }
        
        # Step 2: Grant Administrators full control
        Write-Debug "Granting Administrators access..."
        $output = icacls $Path /grant "Administrators:(OI)(CI)(F)" 2>&1
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to grant Administrators access: $output"
        }
        
        # Step 3: Deny Everyone
        Write-Debug "Denying Everyone access..."
        $output = icacls $Path /deny "Everyone:(OI)(CI)(F)" 2>&1
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to deny Everyone access: $output"
        }
        
        Write-Debug "Lock applied successfully"
        return $true
        
    } catch {
        Write-Debug "Lock failed: $($_.Exception.Message)"
        throw
    }
}

function Unlock-PathACL {
    param(
        [string]$Path,
        [switch]$DryRun
    )
    
    Write-Debug "Unlocking: $Path"
    
    if ($DryRun) {
        Write-DryRun "Would remove deny rule for Everyone"
        Write-DryRun "Would restore inheritance for: $Path"
        return $true
    }
    
    try {
        # Step 1: Remove deny rule
        Write-Debug "Removing deny rule..."
        $output = icacls $Path /remove:d Everyone 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Failed to remove deny rule (may not exist): $output"
        }
        
        # Step 2: Restore inheritance
        Write-Debug "Restoring inheritance..."
        $output = icacls $Path /inheritance:e 2>&1
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to restore inheritance: $output"
        }
        
        Write-Debug "Unlock completed successfully"
        return $true
        
    } catch {
        Write-Debug "Unlock failed: $($_.Exception.Message)"
        throw
    }
}

function Invoke-Lock {
    param(
        [string]$Path,
        [switch]$Recursive,
        [switch]$DryRun,
        [switch]$Force,
        [switch]$Json,
        [string]$Note
    )
    
    # Check current status
    $status = Get-LockStatus -Path $Path
    if ($status.IsLocked) {
        if ($Json) {
            @{
                success = $false
                error = "Path is already locked"
                path = $Path
            } | ConvertTo-Json
        } else {
            Write-Warning "Path is already locked: $Path"
        }
        return
    }
    
    # Check for Git repository
    if (Test-GitRepository -Path $Path) {
        Write-Warning "Path is inside a Git repository"
        if (!$Force -and !(Confirm-Operation -Message "Lock Git repository?" -Path $Path -Force:$Force)) {
            return
        }
    }
    
    # Check if in use
    if (Test-PathInUse -Path $Path) {
        if (!$Force -and !(Confirm-Operation -Message "Path is in use. Continue?" -Path $Path -Force:$Force)) {
            return
        }
    }
    
    # Confirm operation
    if (!$DryRun -and !$Force) {
        if (!(Confirm-Operation -Message "Lock this path?" -Path $Path -Force:$Force)) {
            Write-Info "Operation cancelled"
            return
        }
    }
    
    # Create backup before locking
    if (!$DryRun) {
        Write-Info "Creating ACL backup..."
        $backupFile = Save-ACLBackup -Path $Path -Note $Note
        Write-Debug "Backup created: $backupFile"
    }
    
    # Perform lock
    try {
        Lock-PathACL -Path $Path -DryRun:$DryRun
        
        if ($Json) {
            @{
                success = $true
                path = $Path
                locked = $true
                dryRun = $DryRun.IsPresent
            } | ConvertTo-Json
        } else {
            if ($DryRun) {
                Write-Info "Dry run completed - no changes made"
            } else {
                Write-Success "Path locked: $Path"
                if ($Note) {
                    Write-Info "Note: $Note"
                }
            }
        }
        
    } catch {
        if ($Json) {
            @{
                success = $false
                error = $_.Exception.Message
                path = $Path
            } | ConvertTo-Json
        } else {
            Write-Error "Failed to lock path: $($_.Exception.Message)"
        }
    }
}

function Invoke-Unlock {
    param(
        [string]$Path,
        [switch]$Recursive,
        [switch]$DryRun,
        [switch]$Force,
        [switch]$Json
    )
    
    # Check current status
    $status = Get-LockStatus -Path $Path
    if (!$status.IsLocked) {
        if ($Json) {
            @{
                success = $false
                error = "Path is not locked"
                path = $Path
            } | ConvertTo-Json
        } else {
            Write-Warning "Path is not locked: $Path"
        }
        return
    }
    
    # Confirm operation
    if (!$DryRun -and !$Force) {
        if (!(Confirm-Operation -Message "Unlock this path?" -Path $Path -Force:$Force)) {
            Write-Info "Operation cancelled"
            return
        }
    }
    
    # Perform unlock
    try {
        Unlock-PathACL -Path $Path -DryRun:$DryRun
        
        if ($Json) {
            @{
                success = $true
                path = $Path
                locked = $false
                dryRun = $DryRun.IsPresent
            } | ConvertTo-Json
        } else {
            if ($DryRun) {
                Write-Info "Dry run completed - no changes made"
            } else {
                Write-Success "Path unlocked: $Path"
            }
        }
        
    } catch {
        if ($Json) {
            @{
                success = $false
                error = $_.Exception.Message
                path = $Path
            } | ConvertTo-Json
        } else {
            Write-Error "Failed to unlock path: $($_.Exception.Message)"
        }
    }
}

function Invoke-Status {
    param(
        [string]$Path,
        [switch]$Json
    )
    
    $status = Get-LockStatus -Path $Path
    $backupInfo = Get-BackupInfo -Path $Path
    
    if ($Json) {
        $result = @{
            path = $Path
            isLocked = $status.IsLocked
            canAccess = $status.CanAccess
        }
        
        if ($backupInfo) {
            $result.backup = @{
                exists = $true
                timestamp = $backupInfo.Timestamp
                user = $backupInfo.User
                note = $backupInfo.Note
            }
        }
        
        $result | ConvertTo-Json
    } else {
        Write-ColorOutput "Status for: $Path" -Color Cyan
        Write-Output ""
        
        if ($status.IsLocked) {
            Write-ColorOutput "  🔒 Status: " -Color White -NoNewline
            Write-ColorOutput "LOCKED" -Color Red
        } else {
            Write-ColorOutput "  🔓 Status: " -Color White -NoNewline
            Write-ColorOutput "UNLOCKED" -Color Green
        }
        
        Write-ColorOutput "  🔍 Access: " -Color White -NoNewline
        if ($status.CanAccess) {
            Write-ColorOutput "Yes" -Color Green
        } else {
            Write-ColorOutput "No" -Color Red
        }
        
        if ($backupInfo) {
            Write-Output ""
            Write-ColorOutput "  💾 Backup exists" -Color Cyan
            Write-ColorOutput "     Created: $($backupInfo.Timestamp)" -Color Gray
            Write-ColorOutput "     By: $($backupInfo.User)@$($backupInfo.Computer)" -Color Gray
            if ($backupInfo.Note) {
                Write-ColorOutput "     Note: $($backupInfo.Note)" -Color Gray
            }
        }
        
        Write-Output ""
    }
}
