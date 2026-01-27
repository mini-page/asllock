# Backup/Restore module for acllock

function Get-BackupDirectory {
    param([string]$TargetPath)
    
    $parentDir = Split-Path $TargetPath -Parent
    if (!$parentDir) {
        $parentDir = $TargetPath
    }
    
    return Join-Path $parentDir ".acllock"
}

function Get-BackupFileName {
    param([string]$TargetPath)
    
    $name = Split-Path $TargetPath -Leaf
    $sanitized = $name -replace '[<>:"/\\|?*]', '_'
    return "$sanitized.acl.backup"
}

function Save-ACLBackup {
    param(
        [string]$Path,
        [string]$Note = ""
    )
    
    Write-Debug "Creating ACL backup for: $Path"
    
    $backupDir = Get-BackupDirectory -TargetPath $Path
    if (!(Test-Path $backupDir)) {
        New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
        Write-Debug "Created backup directory: $backupDir"
    }
    
    # Get current ACL
    $acl = Get-Acl -Path $Path
    
    # Create backup metadata
    $backup = @{
        Path = $Path
        Timestamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        User = $env:USERNAME
        Computer = $env:COMPUTERNAME
        Note = $Note
        Owner = $acl.Owner
        Access = @()
    }
    
    # Save access rules
    foreach ($rule in $acl.Access) {
        $backup.Access += @{
            IdentityReference = $rule.IdentityReference.ToString()
            FileSystemRights = $rule.FileSystemRights.ToString()
            AccessControlType = $rule.AccessControlType.ToString()
            IsInherited = $rule.IsInherited
            InheritanceFlags = $rule.InheritanceFlags.ToString()
            PropagationFlags = $rule.PropagationFlags.ToString()
        }
    }
    
    # Save to file
    $backupFile = Join-Path $backupDir (Get-BackupFileName -TargetPath $Path)
    $backup | ConvertTo-Json -Depth 10 | Set-Content -Path $backupFile -Encoding UTF8
    
    Write-Debug "Backup saved to: $backupFile"
    return $backupFile
}

function Restore-ACLBackup {
    param(
        [string]$Path,
        [switch]$Force
    )
    
    Write-Debug "Restoring ACL backup for: $Path"
    
    $backupDir = Get-BackupDirectory -TargetPath $Path
    $backupFile = Join-Path $backupDir (Get-BackupFileName -TargetPath $Path)
    
    if (!(Test-Path $backupFile)) {
        Write-Error "No backup found for: $Path"
        Write-Info "Expected backup at: $backupFile"
        return $false
    }
    
    # Load backup
    try {
        $backup = Get-Content $backupFile -Raw | ConvertFrom-Json
    } catch {
        Write-Error "Failed to read backup file: $($_.Exception.Message)"
        return $false
    }
    
    # Confirm restore
    if (!$Force) {
        Write-Info "Backup information:"
        Write-ColorOutput "  Created: $($backup.Timestamp)" -Color Cyan
        Write-ColorOutput "  By: $($backup.User)@$($backup.Computer)" -Color Cyan
        if ($backup.Note) {
            Write-ColorOutput "  Note: $($backup.Note)" -Color Cyan
        }
        
        if (!(Confirm-Operation -Message "Restore ACL from this backup?" -Path $Path)) {
            return $false
        }
    }
    
    # Restore ACL
    Write-Debug "Restoring ACL..."
    
    try {
        # Get current ACL object
        $acl = Get-Acl -Path $Path
        
        # Clear existing rules
        $acl.Access | ForEach-Object { $acl.RemoveAccessRule($_) | Out-Null }
        
        # Restore owner
        if ($backup.Owner) {
            try {
                $acl.SetOwner([System.Security.Principal.NTAccount]$backup.Owner)
            } catch {
                Write-Warning "Could not restore owner: $($_.Exception.Message)"
            }
        }
        
        # Restore access rules
        foreach ($rule in $backup.Access) {
            if ($rule.IsInherited) { continue }  # Skip inherited rules
            
            $identity = [System.Security.Principal.NTAccount]$rule.IdentityReference
            $rights = [System.Security.AccessControl.FileSystemRights]$rule.FileSystemRights
            $type = [System.Security.AccessControl.AccessControlType]$rule.AccessControlType
            $inheritance = [System.Security.AccessControl.InheritanceFlags]$rule.InheritanceFlags
            $propagation = [System.Security.AccessControl.PropagationFlags]$rule.PropagationFlags
            
            $accessRule = New-Object System.Security.AccessControl.FileSystemAccessRule(
                $identity, $rights, $inheritance, $propagation, $type
            )
            
            $acl.AddAccessRule($accessRule)
        }
        
        # Apply restored ACL
        Set-Acl -Path $Path -AclObject $acl
        
        Write-Success "ACL restored from backup"
        return $true
        
    } catch {
        Write-Error "Failed to restore ACL: $($_.Exception.Message)"
        return $false
    }
}

function Get-BackupInfo {
    param([string]$Path)
    
    $backupDir = Get-BackupDirectory -TargetPath $Path
    $backupFile = Join-Path $backupDir (Get-BackupFileName -TargetPath $Path)
    
    if (!(Test-Path $backupFile)) {
        return $null
    }
    
    try {
        return Get-Content $backupFile -Raw | ConvertFrom-Json
    } catch {
        return $null
    }
}

function Invoke-BackupACL {
    param(
        [string]$Path,
        [switch]$Json
    )
    
    $backupFile = Save-ACLBackup -Path $Path
    
    if ($Json) {
        @{
            success = $true
            path = $Path
            backupFile = $backupFile
        } | ConvertTo-Json
    } else {
        Write-Success "ACL backup created"
        Write-Info "Backup file: $backupFile"
    }
}

function Invoke-RestoreACL {
    param(
        [string]$Path,
        [switch]$Force,
        [switch]$Json
    )
    
    $result = Restore-ACLBackup -Path $Path -Force:$Force
    
    if ($Json) {
        @{
            success = $result
            path = $Path
        } | ConvertTo-Json
    }
}
