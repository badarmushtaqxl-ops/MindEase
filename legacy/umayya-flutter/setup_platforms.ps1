$ErrorActionPreference = 'Stop'

Write-Host 'Preparing MindEase Flutter Android and Web platforms...' -ForegroundColor Green
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'Flutter SDK is not available in PATH. Install Flutter and reopen PowerShell.'
}

Set-Location $PSScriptRoot
flutter create --platforms=android,web .
if ($LASTEXITCODE -ne 0) { throw 'Flutter platform generation failed.' }

flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'Flutter dependency installation failed.' }

Write-Host 'Platform scaffolding is ready. Next run flutter analyze, flutter test, and flutter run.' -ForegroundColor Green
