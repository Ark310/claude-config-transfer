@echo off
REM Convenience launcher: runs the import script with an execution-policy bypass.
REM Right-click > Run as administrator is fine but not required for a per-user install.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Import-ClaudeConfig.ps1" %*
echo.
pause
