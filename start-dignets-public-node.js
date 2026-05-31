$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Port = if ($env:PORT) { $env:PORT } else { "5177" }

Set-Location $Root

Write-Host ""
Write-Host "Starting DigNets local server..." -ForegroundColor Cyan
Write-Host "Local URL: http://localhost:$Port" -ForegroundColor Green

$ip = (Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
  Where-Object { $_.IPAddress -notlike "127.*" -and $_.IPAddress -notlike "169.254*" -and $_.PrefixOrigin -ne "WellKnown" } |
  Select-Object -First 1 -ExpandProperty IPAddress)

if ($ip) {
  Write-Host "Phone/LAN URL: http://$ip`:$Port" -ForegroundColor Green
  Write-Host "This LAN URL works on the same Wi-Fi/network." -ForegroundColor Yellow
}

Start-Process "http://localhost:$Port"
node server.js
