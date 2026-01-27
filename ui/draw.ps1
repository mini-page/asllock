# Terminal UI drawing module

function Clear-Screen {
    Write-Host "`e[2J`e[H" -NoNewline
}

function Draw-Box {
    param(
        [string]$Title,
        [string[]]$Content,
        [int]$Width = 60
    )
    
    $topBorder = "┌" + ("─" * ($Width - 2)) + "┐"
    $bottomBorder = "└" + ("─" * ($Width - 2)) + "┘"
    $emptyLine = "│" + (" " * ($Width - 2)) + "│"
    
    Write-Host $topBorder -ForegroundColor Cyan
    
    if ($Title) {
        $titlePadding = [Math]::Max(0, ($Width - 2 - $Title.Length) / 2)
        $titleLine = "│" + (" " * [Math]::Floor($titlePadding)) + $Title + (" " * [Math]::Ceiling($titlePadding)) + "│"
        Write-Host $titleLine -ForegroundColor Cyan
        Write-Host $emptyLine -ForegroundColor Cyan
    }
    
    foreach ($line in $Content) {
        $padding = [Math]::Max(0, $Width - 2 - $line.Length)
        $contentLine = "│ " + $line + (" " * $padding) + "│"
        Write-Host $contentLine -ForegroundColor White
    }
    
    Write-Host $emptyLine -ForegroundColor Cyan
    Write-Host $bottomBorder -ForegroundColor Cyan
}

function Draw-Menu {
    param(
        [string]$Title,
        [hashtable[]]$Items,
        [string]$Footer
    )
    
    Clear-Screen
    
    Write-Host ""
    Write-ColorOutput "  $Title" -Color Cyan
    Write-Host ""
    Write-Host ("  " + "─" * 50) -ForegroundColor DarkGray
    Write-Host ""
    
    foreach ($item in $Items) {
        $key = $item.Key
        $label = $item.Label
        $color = if ($item.Color) { $item.Color } else { "White" }
        
        Write-ColorOutput "  [$key]" -Color Yellow -NoNewline
        Write-ColorOutput " $label" -Color $color
    }
    
    Write-Host ""
    Write-Host ("  " + "─" * 50) -ForegroundColor DarkGray
    
    if ($Footer) {
        Write-Host ""
        Write-ColorOutput "  $Footer" -Color Gray
    }
}

function Draw-Message {
    param(
        [string]$Message,
        [ValidateSet('Info', 'Success', 'Error', 'Warning')]
        [string]$Type = 'Info'
    )
    
    if (!$Message) { return }
    
    $icon = switch ($Type) {
        'Success' { '✓' }
        'Error' { '✗' }
        'Warning' { '⚠' }
        default { 'ℹ' }
    }
    
    $color = switch ($Type) {
        'Success' { 'Green' }
        'Error' { 'Red' }
        'Warning' { 'Yellow' }
        default { 'Cyan' }
    }
    
    Write-Host ""
    Write-ColorOutput "  $icon $Message" -Color $color
    Write-Host ""
}

function Read-KeyPress {
    param(
        [string]$Prompt = "Press any key to continue..."
    )
    
    Write-Host ""
    Write-ColorOutput "  $Prompt" -Color Gray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Read-PathInput {
    param(
        [string]$Prompt = "Enter path"
    )
    
    Write-Host ""
    Write-ColorOutput "  $Prompt" -Color Yellow
    Write-Host "  " -NoNewline
    return Read-Host
}

function Show-Progress {
    param(
        [string]$Activity,
        [int]$PercentComplete
    )
    
    $barLength = 40
    $filledLength = [Math]::Floor($barLength * $PercentComplete / 100)
    $emptyLength = $barLength - $filledLength
    
    $bar = "[" + ("█" * $filledLength) + ("░" * $emptyLength) + "]"
    
    Write-Host "`r  $Activity $bar $PercentComplete%" -NoNewline
}
