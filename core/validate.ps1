# Validation module for acllock

function Test-IsAdmin {
    $currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Resolve-TargetPath {
    param(
        [string]$Path
    )
    
    Write-Debug "Resolving path: $Path"
    
    # Check if path exists
    if (!(Test-Path $Path)) {
        Write-Error "Path does not exist: $Path"
        return $null
    }
    
    # Resolve to absolute path
    $resolvedPath = (Resolve-Path $Path).Path
    Write-Debug "Resolved to: $resolvedPath"
    
    # Check if on NTFS volume
    $drive = [System.IO.Path]::GetPathRoot($resolvedPath)
    $driveInfo = Get-WmiObject Win32_LogicalDisk -Filter "DeviceID='$($drive.TrimEnd('\'))'"
    
    if ($driveInfo.FileSystem -ne "NTFS") {
        Write-Error "Path must be on NTFS volume. Current filesystem: $($driveInfo.FileSystem)"
        return $null
    }
    
    Write-Debug "Volume filesystem: NTFS ✓"
    
    # Check if path is the acllock installation directory
    if ($resolvedPath -eq $script:ScriptRoot -or $resolvedPath.StartsWith("$script:ScriptRoot\")) {
        Write-Error "Cannot lock acllock installation directory"
        return $null
    }
    
    # Check if path is a system directory (exclude temp directories)
    $tempPaths = @(
        $env:TEMP,
        $env:TMP,
        [System.IO.Path]::GetTempPath()
    )
    
    $isTempPath = $false
    foreach ($tempPath in $tempPaths) {
        if ($tempPath -and ($resolvedPath -eq $tempPath -or $resolvedPath.StartsWith("$tempPath\"))) {
            $isTempPath = $true
            break
        }
    }
    
    # Only check system paths if not in temp
    $systemPaths = @(
        $env:SystemRoot,
        "$env:SystemRoot\System32",
        $env:ProgramFiles,
        ${env:ProgramFiles(x86)}
    )
    
    if (!$isTempPath) {
        foreach ($sysPath in $systemPaths) {
            if ($sysPath -and ($resolvedPath -eq $sysPath -or $resolvedPath.StartsWith("$sysPath\"))) {
                Write-Warning "Attempting to lock system directory: $resolvedPath"
                
                if (!$Force) {
                    $response = Read-Host "This is a system directory. Continue? (yes/no)"
                    if ($response -ne 'yes') {
                        Write-Info "Operation cancelled"
                        return $null
                    }
                }
                break
            }
        }
    }
    
    return $resolvedPath
}

function Test-PathInUse {
    param(
        [string]$Path
    )
    
    Write-Debug "Checking if path is in use: $Path"
    
    $processes = @()
    
    if (Test-Path $Path -PathType Leaf) {
        # Single file
        try {
            $file = [System.IO.File]::Open($Path, 'Open', 'Read', 'None')
            $file.Close()
            return $false
        } catch {
            Write-Warning "File is currently in use: $Path"
            return $true
        }
    } else {
        # Directory - check for open handles (if handle.exe available)
        if (Get-Command handle.exe -ErrorAction SilentlyContinue) {
            $handles = handle.exe -nobanner $Path 2>$null
            if ($handles -and $handles.Count -gt 0) {
                Write-Warning "Directory has open handles: $Path"
                return $true
            }
        }
    }
    
    return $false
}

function Test-GitRepository {
    param(
        [string]$Path
    )
    
    $current = $Path
    while ($current) {
        if (Test-Path (Join-Path $current ".git")) {
            return $true
        }
        $parent = Split-Path $current -Parent
        if ($parent -eq $current) { break }
        $current = $parent
    }
    return $false
}

function Confirm-Operation {
    param(
        [string]$Message,
        [string]$Path,
        [switch]$Force
    )
    
    if ($Force) {
        return $true
    }
    
    Write-ColorOutput $Message -Color Yellow
    Write-ColorOutput "Path: $Path" -Color Cyan
    $response = Read-Host "Continue? (yes/no)"
    
    return ($response -eq 'yes')
}
