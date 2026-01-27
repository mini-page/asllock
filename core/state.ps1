# State management module for TUI

$script:AppState = @{
    Screen = "Menu"
    Path = $null
    Message = $null
    MessageType = "Info"  # Info, Success, Error, Warning
}

function Get-AppState {
    return $script:AppState
}

function Set-AppState {
    param(
        [string]$Screen,
        [string]$Path,
        [string]$Message,
        [string]$MessageType = "Info"
    )
    
    if ($Screen) { $script:AppState.Screen = $Screen }
    if ($Path) { $script:AppState.Path = $Path }
    if ($Message) { 
        $script:AppState.Message = $Message
        $script:AppState.MessageType = $MessageType
    }
}

function Clear-Message {
    $script:AppState.Message = $null
    $script:AppState.MessageType = "Info"
}

function Reset-AppState {
    $script:AppState = @{
        Screen = "Menu"
        Path = $null
        Message = $null
        MessageType = "Info"
    }
}
