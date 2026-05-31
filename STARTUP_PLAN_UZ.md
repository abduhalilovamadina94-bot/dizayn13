$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Tools = Join-Path $Root "tools"
$Cloudflared = Join-Path $Tools "cloudflared.exe"
$Port = if ($env:PORT) { $env:PORT } else { "5177" }

Set-Location $Root
New-Item -ItemType Directory -Force $Tools | Out-Null

Write-Host ""
Write-Host "DigNets public internet launcher" -ForegroundColor Cyan
Write-Host "GitHub kerak emas. Bu script Cloudflare Quick Tunnel orqali public HTTPS link yaratadi." -ForegroundColor Cyan
Write-Host ""

if (!(Test-Path $Cloudflared)) {
  Write-Host "Downloading cloudflared..." -ForegroundColor Yellow
  $Url = "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe"
  Invoke-WebRequest -Uri $Url -OutFile $Cloudflared
}

Write-Host "Starting DigNets on http://localhost:$Port ..." -ForegroundColor Green
$server = Start-Process -FilePath "node" -ArgumentList "server.js" -WorkingDirectory $Root -WindowStyle Hidden -PassThru
Start-Sleep -Seconds 2

try {
  Invoke-WebRequest -UseBasicParsing "http://localhost:$Port/api/health" | Out-Null
} catch {
  Write-Host "Server did not answer yet. Waiting..." -ForegroundColor Yellow
  Start-Sleep -Seconds 2
}

Write-Host ""
Write-Host "Creating public URL." -ForegroundColor Green
Write-Host "When you see 'https://...trycloudflare.com', copy that link." -ForegroundColor Green
Write-Host "Keep this window open while people use DigNets." -ForegroundColor Yellow
Write-Host "Press CTRL+C to stop public server." -ForegroundColor Yellow
Write-Host ""

try {
  & $Cloudflared tunnel --url "http://localhost:$Port" --loglevel info
} finally {
  if ($server -and !$server.HasExited) {
    Stop-Process -Id $server.Id -Force
  }
}
