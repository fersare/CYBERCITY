@echo off
setlocal
if exist "C:\Users\fer06\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe" (
    "C:\Users\fer06\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe" -NoProfile -File "%~dp0LIMPIAR_GENERADOS.ps1"
) else (
    powershell.exe -NoProfile -File "%~dp0LIMPIAR_GENERADOS.ps1"
)
echo.
pause
