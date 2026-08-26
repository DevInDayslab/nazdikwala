# Run the vendor app on a USB-connected physical Android device.
# Uses adb reverse so the phone can reach the backend on your PC via localhost.

$ErrorActionPreference = "Stop"

$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
if (-not (Test-Path $adb)) {
    $adb = "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe"
}
if (-not (Test-Path $adb)) {
    Write-Error "adb not found. Install Android SDK platform-tools or set LOCALAPPDATA\Android\Sdk."
}

$appRoot = Join-Path $PSScriptRoot ".."
$deviceConfig = Join-Path $appRoot "assets\config\device.json"

$apiBaseUrl = "http://127.0.0.1:8080"
if (Test-Path $deviceConfig) {
    $json = Get-Content $deviceConfig -Raw | ConvertFrom-Json
    if ($json.API_BASE_URL) {
        $apiBaseUrl = [string]$json.API_BASE_URL
    }
}

Write-Host "Checking device..."
& $adb devices

Write-Host "Forwarding phone localhost:8080 -> PC localhost:8080 ..."
& $adb reverse tcp:8080 tcp:8080
& $adb reverse --list

Write-Host "API base URL: $apiBaseUrl"
Write-Host "Starting Flutter ..."
& flutter run --dart-define=API_BASE_URL=$apiBaseUrl

Write-Host ""
Write-Host "Backend must be running: bun run dev (in backend/)"
