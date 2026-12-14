$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$appDir = Join-Path $root 'flutter_app'
$distDir = Join-Path $root 'dist'
$flutter = if (Test-Path 'C:\src\flutter\bin\flutter.bat') { 'C:\src\flutter\bin\flutter.bat' } else { 'flutter' }
$env:PATH = "C:\src\flutter\bin;$env:PATH"

$devMode = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock' -ErrorAction SilentlyContinue).AllowDevelopmentWithoutDevLicense
if ($devMode -ne 1) {
  Write-Host 'Windows Developer Mode is not enabled yet.' -ForegroundColor Yellow
  Write-Host 'Run scripts\setup-windows-exe.ps1 as Administrator first (or enable Developer Mode in Settings -> System -> For developers).' -ForegroundColor Yellow
  exit 1
}

Write-Host 'Building Windows Desktop Release EXE...' -ForegroundColor Cyan
Set-Location $appDir
& $flutter pub get
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

& $flutter build windows --release
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$srcRelease = Join-Path $appDir 'build\windows\x64\runner\Release'
$dstFolder = Join-Path $distDir 'MealDelivery-Windows-x64'
$dstZip = Join-Path $distDir 'MealDelivery-Windows-x64.zip'

New-Item -ItemType Directory -Force -Path $distDir | Out-Null
if (Test-Path $dstFolder) { Remove-Item -Recurse -Force $dstFolder }
Copy-Item $srcRelease $dstFolder -Recurse -Force

if (Test-Path $dstZip) { Remove-Item -Force $dstZip }
Compress-Archive -Path "$dstFolder\*" -DestinationPath $dstZip -Force

Write-Host "SUCCESS! Windows Desktop EXE ready at:" -ForegroundColor Green
Write-Host "  EXE: $dstFolder\meal_delivery_app.exe" -ForegroundColor Green
Write-Host "  ZIP: $dstZip" -ForegroundColor Green
