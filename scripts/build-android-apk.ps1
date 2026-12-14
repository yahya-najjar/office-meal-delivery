$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$appDir = Join-Path $root 'flutter_app'
$distDir = Join-Path $root 'dist'
$flutter = if (Test-Path 'C:\src\flutter\bin\flutter.bat') { 'C:\src\flutter\bin\flutter.bat' } else { 'flutter' }

if (Test-Path 'C:\src\jdk-17') { $env:JAVA_HOME = 'C:\src\jdk-17' }
if (Test-Path 'C:\src\android-sdk') {
  $env:ANDROID_HOME = 'C:\src\android-sdk'
  $env:ANDROID_SDK_ROOT = 'C:\src\android-sdk'
}
$env:PATH = "C:\src\flutter\bin;C:\src\jdk-17\bin;C:\src\android-sdk\platform-tools;$env:PATH"

Write-Host 'Building Android Release APK...' -ForegroundColor Cyan
Set-Location $appDir
& $flutter build apk --release
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

New-Item -ItemType Directory -Force -Path $distDir | Out-Null
$srcApk = Join-Path $appDir 'build\app\outputs\flutter-apk\app-release.apk'
$dstApk = Join-Path $distDir 'MealDelivery-Android.apk'
Copy-Item $srcApk $dstApk -Force

$sizeMB = [math]::Round((Get-Item $dstApk).Length / 1MB, 2)
Write-Host "SUCCESS! Android APK built at: $dstApk ($sizeMB MB)" -ForegroundColor Green
