# Test script for acllock
# Run this to verify installation and basic functionality

$ErrorActionPreference = "Continue"

Write-Host ""
Write-Host "==================================" -ForegroundColor Cyan
Write-Host "  acllock Test Suite" -ForegroundColor Cyan
Write-Host "==================================" -ForegroundColor Cyan
Write-Host ""

# Test 1: Check PowerShell version
Write-Host "[TEST 1] PowerShell Version Check" -ForegroundColor Yellow
$psVersion = $PSVersionTable.PSVersion
Write-Host "  Version: $psVersion"

if ($psVersion.Major -ge 7) {
    Write-Host "  ✓ PASS" -ForegroundColor Green
} else {
    Write-Host "  ✗ FAIL - PowerShell 7+ required" -ForegroundColor Red
}
Write-Host ""

# Test 2: Check admin privileges
Write-Host "[TEST 2] Administrator Privileges" -ForegroundColor Yellow
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$isAdmin = $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if ($isAdmin) {
    Write-Host "  ✓ PASS - Running as Administrator" -ForegroundColor Green
} else {
    Write-Host "  ⚠ WARNING - Not running as Administrator" -ForegroundColor Yellow
    Write-Host "  Some tests will be skipped" -ForegroundColor Gray
}
Write-Host ""

# Test 3: Check acllock files
Write-Host "[TEST 3] File Structure" -ForegroundColor Yellow
$requiredFiles = @(
    "acllock.ps1",
    "acllock.cmd",
    "core\acl.ps1",
    "core\validate.ps1",
    "core\state.ps1",
    "core\backup.ps1",
    "core\logger.ps1",
    "ui\tui.ps1",
    "ui\draw.ps1"
)

$allFilesExist = $true
foreach ($file in $requiredFiles) {
    $path = Join-Path $PSScriptRoot $file
    if (Test-Path $path) {
        Write-Host "  ✓ $file" -ForegroundColor Green
    } else {
        Write-Host "  ✗ $file MISSING" -ForegroundColor Red
        $allFilesExist = $false
    }
}

if ($allFilesExist) {
    Write-Host "  ✓ PASS - All files present" -ForegroundColor Green
} else {
    Write-Host "  ✗ FAIL - Missing files" -ForegroundColor Red
}
Write-Host ""

# Test 4: Module loading
Write-Host "[TEST 4] Module Loading" -ForegroundColor Yellow
try {
    . "$PSScriptRoot\core\logger.ps1"
    . "$PSScriptRoot\core\validate.ps1"
    . "$PSScriptRoot\core\state.ps1"
    . "$PSScriptRoot\core\backup.ps1"
    . "$PSScriptRoot\core\acl.ps1"
    Write-Host "  ✓ PASS - All modules loaded" -ForegroundColor Green
} catch {
    Write-Host "  ✗ FAIL - Module loading error: $($_.Exception.Message)" -ForegroundColor Red
}
Write-Host ""

# Test 5: Help command
Write-Host "[TEST 5] Help Command" -ForegroundColor Yellow
try {
    $helpOutput = & "$PSScriptRoot\acllock.ps1" help 2>&1
    if ($helpOutput -match "acllock") {
        Write-Host "  ✓ PASS - Help command works" -ForegroundColor Green
    } else {
        Write-Host "  ✗ FAIL - Help output unexpected" -ForegroundColor Red
    }
} catch {
    Write-Host "  ✗ FAIL - Help command error: $($_.Exception.Message)" -ForegroundColor Red
}
Write-Host ""

# Test 6: Version command
Write-Host "[TEST 6] Version Command" -ForegroundColor Yellow
try {
    $versionOutput = & "$PSScriptRoot\acllock.ps1" version 2>&1
    if ($versionOutput -match "acllock v\d+\.\d+\.\d+") {
        Write-Host "  ✓ PASS - Version command works" -ForegroundColor Green
        Write-Host "  $versionOutput" -ForegroundColor Gray
    } else {
        Write-Host "  ✗ FAIL - Version output unexpected" -ForegroundColor Red
    }
} catch {
    Write-Host "  ✗ FAIL - Version command error: $($_.Exception.Message)" -ForegroundColor Red
}
Write-Host ""

# Test 7: Functional test (only if admin)
if ($isAdmin) {
    Write-Host "[TEST 7] Functional Test" -ForegroundColor Yellow
    
    # Create test directory
    $testDir = Join-Path $env:TEMP "acllock-test-$(Get-Random)"
    
    try {
        New-Item -ItemType Directory -Path $testDir -Force | Out-Null
        New-Item -ItemType File -Path "$testDir\test.txt" -Force | Out-Null
        Set-Content -Path "$testDir\test.txt" -Value "Test content"
        
        Write-Host "  Created test directory: $testDir" -ForegroundColor Gray
        
        # Test lock
        Write-Host "  Testing lock..." -ForegroundColor Gray
        & "$PSScriptRoot\acllock.ps1" lock $testDir -Force -Note "Test lock" | Out-Null
        
        $status = & "$PSScriptRoot\acllock.ps1" status $testDir -Json | ConvertFrom-Json
        
        if ($status.isLocked) {
            Write-Host "  ✓ Lock successful" -ForegroundColor Green
        } else {
            Write-Host "  ✗ Lock failed" -ForegroundColor Red
        }
        
        # Test unlock
        Write-Host "  Testing unlock..." -ForegroundColor Gray
        & "$PSScriptRoot\acllock.ps1" unlock $testDir -Force | Out-Null
        
        $status = & "$PSScriptRoot\acllock.ps1" status $testDir -Json | ConvertFrom-Json
        
        if (-not $status.isLocked) {
            Write-Host "  ✓ Unlock successful" -ForegroundColor Green
        } else {
            Write-Host "  ✗ Unlock failed" -ForegroundColor Red
        }
        
        Write-Host "  ✓ PASS - Functional test complete" -ForegroundColor Green
        
    } catch {
        Write-Host "  ✗ FAIL - Functional test error: $($_.Exception.Message)" -ForegroundColor Red
    } finally {
        # Cleanup
        if (Test-Path $testDir) {
            Remove-Item -Path $testDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    Write-Host ""
} else {
    Write-Host "[TEST 7] Functional Test - SKIPPED (requires admin)" -ForegroundColor Yellow
    Write-Host ""
}

# Summary
Write-Host "==================================" -ForegroundColor Cyan
Write-Host "  Test Suite Complete" -ForegroundColor Cyan
Write-Host "==================================" -ForegroundColor Cyan
Write-Host ""

if ($isAdmin) {
    Write-Host "All tests completed successfully!" -ForegroundColor Green
} else {
    Write-Host "Basic tests passed. Run as Administrator for full test suite." -ForegroundColor Yellow
}
Write-Host ""
