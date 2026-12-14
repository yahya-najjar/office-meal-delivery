# Run this script ONCE as Administrator (Right-click PowerShell -> Run as Administrator)
# It enables Windows Developer Mode (for Flutter plugin symlinks) and installs
# Visual Studio 2022 Build Tools with the C++ Desktop workload required to compile Windows .exe apps.

$ErrorActionPreference = 'Stop'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
  [Security.Principal.WindowsBuiltInRole]::Administrator
)
if (-not $isAdmin) {
  Write-Host 'Elevating to Administrator to enable Developer Mode and install Visual Studio C++ Build Tools...' -ForegroundColor Yellow
  Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
  exit 0
}

Write-Host '1) Enabling Windows Developer Mode...' -ForegroundColor Cyan
New-Item -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock' -Force | Out-Null
Set-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock' -Name 'AllowDevelopmentWithoutDevLicense' -Value 1 -Type DWord

Write-Host '2) Installing Visual Studio 2022 Community / Build Tools (Desktop development with C++)...' -ForegroundColor Cyan
winget install --id Microsoft.VisualStudio.2022.Community --exact --source winget --accept-package-agreements --accept-source-agreements --override "--quiet --wait --norestart --add Microsoft.VisualStudio.Workload.NativeDesktop --includeRecommended"

Write-Host '3) Verifying Flutter Windows toolchain...' -ForegroundColor Cyan
$flutter = if (Test-Path 'C:\src\flutter\bin\flutter.bat') { 'C:\src\flutter\bin\flutter.bat' } else { 'flutter' }
& $flutter doctor

Write-Host ''
Write-Host 'Done! Now run scripts\build-windows-exe.ps1 to build your Windows Desktop .exe.' -ForegroundColor Green
Read-Host 'Press Enter to close'
