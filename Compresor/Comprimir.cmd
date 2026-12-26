@echo off
setlocal
cd /d "%~dp0"
where pwsh.exe >nul 2>&1 || goto buscar
where node.exe >nul 2>&1 || goto buscar
goto ejecutar
:buscar
for /f "delims=" %%D in ('powershell.exe -NoProfile -Command "(Get-AppxPackage OpenAI.CodexPrimaryRuntime*).InstallLocation"') do set "PATH=%%D\dependencies\native\powershell;%%D\dependencies\node\bin;%PATH%"
where pwsh.exe >nul 2>&1 || goto falta
where node.exe >nul 2>&1 || goto falta
:ejecutar
pwsh.exe -NoProfile -STA -File Inicio.ps1 %*
if "%~1"=="" pause
exit /b
:falta
echo Se requiere PowerShell 7 y Node.js 18 o superior.
pause
