param(
  [string]$Owner = "abduhalilovamadina94-bot",
  [string]$Repo = "Digital-Networks",
  [string]$Branch = "main"
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Api = "https://api.github.com/repos/$Owner/$Repo/contents"

Write-Host "DigNets GitHub fixer" -ForegroundColor Cyan
Write-Host "Repo: $Owner/$Repo ($Branch)"
Write-Host ""
Write-Host "Token kerak: GitHub fine-grained token with Contents: Read and write." -ForegroundColor Yellow
$SecureToken = Read-Host "GitHub token" -AsSecureString
$Token = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($SecureToken))

$Headers = @{
  Authorization = "Bearer $Token"
  Accept = "application/vnd.github+json"
  "X-GitHub-Api-Version" = "2022-11-28"
  "User-Agent" = "DigNets-Deployer"
}

function To-Base64File($Path) {
  [Convert]::ToBase64String([IO.File]::ReadAllBytes($Path))
}

function Get-RemoteFile($Path) {
  $Url = "$Api/$Path" + "?ref=$Branch"
  try {
    Invoke-RestMethod -Method Get -Uri $Url -Headers $Headers
  } catch {
    $status = $_.Exception.Response.StatusCode.value__
    if ($status -eq 404) { return $null }
    throw
  }
}

function Delete-RemoteFile($Path) {
  $Remote = Get-RemoteFile $Path
  if ($null -eq $Remote) {
    Write-Host "Skip delete: $Path not found"
    return
  }
  $Body = @{
    message = "Remove broken $Path"
    sha = $Remote.sha
    branch = $Branch
  } | ConvertTo-Json
  Invoke-RestMethod -Method Delete -Uri "$Api/$Path" -Headers $Headers -Body $Body -ContentType "application/json" | Out-Null
  Write-Host "Deleted: $Path" -ForegroundColor Green
}

function Upload-File($LocalPath, $RemotePath) {
  $Remote = Get-RemoteFile $RemotePath
  $Payload = @{
    message = "Update $RemotePath for DigNets deploy"
    content = To-Base64File $LocalPath
    branch = $Branch
  }
  if ($null -ne $Remote) { $Payload.sha = $Remote.sha }
  $Body = $Payload | ConvertTo-Json
  Invoke-RestMethod -Method Put -Uri "$Api/$RemotePath" -Headers $Headers -Body $Body -ContentType "application/json" | Out-Null
  Write-Host "Uploaded: $RemotePath" -ForegroundColor Green
}

Delete-RemoteFile "Dockerfile"

$Files = @(
  "package.json",
  "server.js",
  "render.yaml",
  "README.md",
  "STARTUP_PLAN_UZ.md",
  "DEPLOY_PUBLIC_SERVER_UZ.md",
  ".gitignore",
  ".env.example",
  "public/index.html",
  "public/app.js",
  "public/styles.css",
  "public/logo.svg",
  "public/manifest.json",
  "public/sw.js",
  "public/uploads/.gitkeep"
)

foreach ($File in $Files) {
  $Local = Join-Path $Root $File
  if (Test-Path $Local) {
    $RemotePath = $File.Replace("\", "/")
    Upload-File $Local $RemotePath
  } else {
    Write-Host "Missing local file: $File" -ForegroundColor Yellow
  }
}

Write-Host ""
Write-Host "Done. Render should auto-deploy from GitHub. If not, press Manual Deploy in Render." -ForegroundColor Cyan
