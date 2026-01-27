#Requires -Version 7.0
#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Installer for acllock - ACL-based file locking utility
.DESCRIPTION
    Installs acllock to Program Files and adds to system PATH
#>

param(
    [string]$InstallPath = "$env:ProgramFiles\acllock"
)

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "  Installing acllock..." -ForegroundColor Cyan
Write-Host ""

# Get script directory (where acllock files are)
$SourcePath = Split-Path -Parent $MyInvocation.MyCommand.Path

# Check if already installed
if (Test-Path $InstallPath) {
    Write-Host "  Existing installation found at: $InstallPath" -ForegroundColor Yellow
    $response = Read-Host "  Overwrite? (yes/no)"
    if ($response -ne 'yes') {
        Write-Host "  Installation cancelled" -ForegroundColor Yellow
        exit 0
    }
    Write-Host "  Removing existing installation..." -ForegroundColor Yellow
    Remove-Item -Path $InstallPath -Recurse -Force
}

# Create installation directory
Write-Host "  Creating installation directory..." -ForegroundColor White
New-Item -ItemType Directory -Path $InstallPath -Force | Out-Null

# Copy files
Write-Host "  Copying files..." -ForegroundColor White
$filesToCopy = @(
    "acllock.ps1",
    "acllock.cmd",
    "core\*.ps1",
    "ui\*.ps1"
)

foreach ($pattern in $filesToCopy) {
    $items = Get-Item (Join-Path $SourcePath $pattern) -ErrorAction SilentlyContinue
    foreach ($item in $items) {
        $relativePath = $item.FullName.Substring($SourcePath.Length + 1)
        $destPath = Join-Path $InstallPath $relativePath
        $destDir = Split-Path $destPath -Parent
        
        if (!(Test-Path $destDir)) {
            New-Item -ItemType Directory -Path $destDir -Force | Out-Null
        }
        
        Copy-Item -Path $item.FullName -Destination $destPath -Force
        Write-Host "    ✓ $relativePath" -ForegroundColor Green
    }
}

# Add to PATH if not already there
Write-Host "  Updating system PATH..." -ForegroundColor White
$currentPath = [Environment]::GetEnvironmentVariable("Path", "Machine")

if ($currentPath -notlike "*$InstallPath*") {
    $newPath = "$currentPath;$InstallPath"
    [Environment]::SetEnvironmentVariable("Path", $newPath, "Machine")
    Write-Host "    ✓ Added to system PATH" -ForegroundColor Green
} else {
    Write-Host "    ℹ Already in system PATH" -ForegroundColor Cyan
}

# Verify installation
Write-Host ""
Write-Host "  Verifying installation..." -ForegroundColor White

$exePath = Join-Path $InstallPath "acllock.cmd"
if (Test-Path $exePath) {
    Write-Host "    ✓ Installation verified" -ForegroundColor Green
} else {
    Write-Host "    ✗ Installation verification failed" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "  ✓ Installation complete!" -ForegroundColor Green
Write-Host ""
Write-Host "  Usage:" -ForegroundColor Yellow
Write-Host "    acllock lock `"C:\Path`"" -ForegroundColor White
Write-Host "    acllock unlock `"C:\Path`"" -ForegroundColor White
Write-Host "    acllock status `"C:\Path`"" -ForegroundColor White
Write-Host "    acllock tui" -ForegroundColor White
Write-Host ""
Write-Host "  Note: You may need to restart your terminal for PATH changes to take effect" -ForegroundColor Gray
Write-Host ""
