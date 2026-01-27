@echo off
REM acllock wrapper for Windows Command Prompt
REM This ensures PowerShell runs without loading profiles (fast startup)

pwsh.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0acllock.ps1" %*
exit /b %ERRORLEVEL%
