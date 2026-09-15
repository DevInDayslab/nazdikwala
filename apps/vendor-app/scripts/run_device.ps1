# Run the vendor app on a USB-connected physical Android device.
# Uses adb reverse so the phone can reach the backend on your PC via localhost.
param(
    [switch]$SyncConfigOnly
)

$ErrorActionPreference = "Stop"

$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
if (-not (Test-Path $adb)) {
    $adb = "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe"
}
if (-not (Test-Path $adb)) {
    Write-Error "adb not found. Install Android SDK platform-tools or set LOCALAPPDATA\Android\Sdk."
}

$appRoot = Join-Path $PSScriptRoot ".."
$dotEnvFile = Join-Path $appRoot ".env"
$customerDotEnvFile = Join-Path $appRoot "..\customer-app\.env"
$deviceConfig = Join-Path $appRoot "assets\config\device.json"
$msg91Asset = Join-Path $appRoot "assets\config\msg91.json"

function Read-DotEnvFile {
    param([string]$Path)

    $values = @{}
    if (-not (Test-Path $Path)) {
        return $values
    }

    Get-Content $Path | ForEach-Object {
        $line = $_.Trim()
        if ($line.Length -eq 0 -or $line.StartsWith("#")) {
            return
        }

        $parts = $line -split "=", 2
        if ($parts.Length -ne 2) {
            return
        }

        $key = $parts[0].Trim()
        $value = $parts[1].Trim().Trim('"').Trim("'")
        if ($key.Length -gt 0) {
            $values[$key] = $value
        }
    }

    return $values
}

$config = Read-DotEnvFile -Path $dotEnvFile

foreach ($fallbackPath in @($customerDotEnvFile)) {
    if (-not (Test-Path $fallbackPath)) {
        continue
    }
    $fallback = Read-DotEnvFile -Path $fallbackPath
    foreach ($key in @("MSG91_WIDGET_ID", "MSG91_WIDGET_AUTH_TOKEN", "API_BASE_URL")) {
        if (
            (-not $config.ContainsKey($key) -or [string]::IsNullOrWhiteSpace($config[$key])) -and
            $fallback.ContainsKey($key) -and
            -not [string]::IsNullOrWhiteSpace($fallback[$key])
        ) {
            $config[$key] = $fallback[$key]
        }
    }
}

$apiBaseUrl = if ($config["API_BASE_URL"]) { $config["API_BASE_URL"] } else { "http://127.0.0.1:8080" }
if (Test-Path $deviceConfig) {
    $json = Get-Content $deviceConfig -Raw | ConvertFrom-Json
    if ($json.API_BASE_URL) {
        $apiBaseUrl = [string]$json.API_BASE_URL
    }
}

$widgetId = [string]$config["MSG91_WIDGET_ID"]
$widgetAuthToken = [string]$config["MSG91_WIDGET_AUTH_TOKEN"]
$msg91Configured = -not [string]::IsNullOrWhiteSpace($widgetId) -and -not [string]::IsNullOrWhiteSpace($widgetAuthToken)
if (-not $msg91Configured) {
    $widgetId = ""
    $widgetAuthToken = ""
}

# Empty MSG91 credentials are valid for local/dev direct backend OTP.
$msg91Config = [ordered]@{
    MSG91_WIDGET_ID = if ($msg91Configured) { $widgetId } else { "" }
    MSG91_WIDGET_AUTH_TOKEN = if ($msg91Configured) { $widgetAuthToken } else { "" }
}
$msg91Config | ConvertTo-Json | Set-Content -Path $msg91Asset -Encoding UTF8
Write-Host "Synced MSG91 config to assets/config/msg91.json"

if ($SyncConfigOnly) {
    Write-Host "Config sync complete. Restart the app with: flutter run"
    exit 0
}

Write-Host "Checking device..."
& $adb devices

Write-Host "Forwarding phone localhost:8080 -> PC localhost:8080 ..."
& $adb reverse tcp:8080 tcp:8080
& $adb reverse --list

$flutterArgs = @(
    "run",
    "--dart-define=API_BASE_URL=$apiBaseUrl",
    "--dart-define=MSG91_WIDGET_ID=$widgetId",
    "--dart-define=MSG91_WIDGET_AUTH_TOKEN=$widgetAuthToken"
)

Write-Host "API base URL: $apiBaseUrl"
if ($msg91Configured) {
    Write-Host "Starting Flutter with MSG91 widget credentials from .env ..."
} else {
    Write-Host "Starting Flutter with direct backend OTP (MSG91 widget disabled) ..."
}
& flutter @flutterArgs

Write-Host ""
Write-Host "Backend must be running: bun run dev (in backend/)"
