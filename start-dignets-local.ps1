@echo off
title DigNets Public Server
set "DIR=%~dp0"
if exist "%DIR%start-dignets-public.ps1" (
  cd /d "%DIR%"
  if exist "%DIR%start-dignets-public-node.js" (
    node "%DIR%start-dignets-public-node.js"
  ) else (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%DIR%start-dignets-public.ps1"
  )
) else (
  echo DigNets files were not extracted.
  echo.
  echo Please right-click DigNets.zip and choose "Extract All", then open the extracted folder and run this file again.
  echo.
  echo Uzbek:
  echo Zip ichidan bosmang. DigNets.zip ni avval Extract All qiling, keyin papka ichidan Run-DigNets-Public.bat ni bosing.
)
pause
