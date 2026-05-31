@echo off
set "DIR=%~dp0"
if exist "%DIR%start-dignets-local.ps1" (
  cd /d "%DIR%"
  powershell -NoProfile -ExecutionPolicy Bypass -File "%DIR%start-dignets-local.ps1"
) else (
  echo DigNets files were not extracted.
  echo.
  echo Please right-click DigNets.zip and choose "Extract All", then open the extracted folder and run this file again.
  echo.
  echo Uzbek:
  echo Zip ichidan bosmang. DigNets.zip ni avval Extract All qiling, keyin papka ichidan Run-DigNets-Local.bat ni bosing.
)
pause
