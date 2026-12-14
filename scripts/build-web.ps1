$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$appDir = Join-Path $root 'flutter_app'
$publicDir = Join-Path $root 'backend\public'
$flutter = if (Test-Path 'C:\src\flutter\bin\flutter.bat') { 'C:\src\flutter\bin\flutter.bat' } else { 'flutter' }
$env:PATH = "C:\src\flutter\bin;$env:PATH"

Write-Host 'Building Flutter Web Release bundle...' -ForegroundColor Cyan
Set-Location $appDir
& $flutter build web --release
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host 'Syncing Web bundle to backend\public...' -ForegroundColor Cyan
if (Test-Path $publicDir) { Remove-Item -Recurse -Force $publicDir }
Copy-Item (Join-Path $appDir 'build\web') $publicDir -Recurse -Force

Write-Host 'SUCCESS! Web bundle synced to backend\public (ready for local & Render.com deployment).' -ForegroundColor Green
