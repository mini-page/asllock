# Logger module for acllock

$script:LogFile = $null
$script:LogEnabled = $true

function Initialize-Logger {
    $logDir = Join-Path $env:LOCALAPPDATA "acllock"
    if (!(Test-Path $logDir)) {
        New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    }
    $script:LogFile = Join-Path $logDir "acllock.log"
}

function Write-Log {
    param(
        [string]$Message,
        [ValidateSet('INFO', 'WARN', 'ERROR', 'SUCCESS', 'DEBUG')]
        [string]$Level = 'INFO'
    )
    
    if (!$script:LogEnabled -or !$script:LogFile) { return }
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] [$Level] $Message"
    
    try {
        Add-Content -Path $script:LogFile -Value $logEntry -ErrorAction SilentlyContinue
    } catch {
        # Silent fail for logging
    }
}

function Write-ColorOutput {
    param(
        [string]$Message,
        [ValidateSet('Red', 'Green', 'Yellow', 'Cyan', 'Magenta', 'White', 'Gray')]
        [string]$Color = 'White',
        [switch]$NoNewline
    )
    
    $colorMap = @{
        'Red' = "`e[91m"
        'Green' = "`e[92m"
        'Yellow' = "`e[93m"
        'Cyan' = "`e[96m"
        'Magenta' = "`e[95m"
        'White' = "`e[97m"
        'Gray' = "`e[90m"
    }
    
    $reset = "`e[0m"
    $colorCode = $colorMap[$Color]
    
    if ($NoNewline) {
        Write-Host "$colorCode$Message$reset" -NoNewline
        return $Message
    } else {
        Write-Host "$colorCode$Message$reset"
    }
}

function Write-Success {
    param([string]$Message)
    Write-ColorOutput "✓ $Message" -Color Green
    Write-Log -Message $Message -Level SUCCESS
}

function Write-Warning {
    param([string]$Message)
    Write-ColorOutput "⚠ $Message" -Color Yellow
    Write-Log -Message $Message -Level WARN
}

function Write-Error {
    param([string]$Message)
    Write-ColorOutput "✗ $Message" -Color Red
    Write-Log -Message $Message -Level ERROR
}

function Write-Info {
    param([string]$Message)
    Write-ColorOutput "ℹ $Message" -Color Cyan
    Write-Log -Message $Message -Level INFO
}

function Write-Debug {
    param([string]$Message)
    if ($VerbosePreference -eq 'Continue') {
        Write-ColorOutput "  $Message" -Color Gray
        Write-Log -Message $Message -Level DEBUG
    }
}

function Write-DryRun {
    param([string]$Message)
    Write-ColorOutput "[DRY RUN] $Message" -Color Magenta
}
