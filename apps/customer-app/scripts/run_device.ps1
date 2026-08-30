# Run the customer app on a USB-connected physical Android device.
# Uses adb reverse so the phone can reach the backend on your PC via localhost.
param(
    [switch]$SyncConfigOnly
)

$ErrorActionPreference = "Stop"

$adb = "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe"
if (-not (Test-Path $adb)) {
    Write-Error "adb not found at $adb"
}

$appRoot = Join-Path $PSScriptRoot ".."
$dotEnvFile = Join-Path $appRoot ".env"
$jsonEnvFile = Join-Path $appRoot "device.env.json"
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

if (Test-Path $jsonEnvFile) {
    $jsonConfig = Get-Content $jsonEnvFile -Raw | ConvertFrom-Json
    foreach ($property in $jsonConfig.PSObject.Properties) {
        if (-not $config.ContainsKey($property.Name) -or [string]::IsNullOrWhiteSpace($config[$property.Name])) {
            $config[$property.Name] = [string]$property.Value
        }
    }
}

$apiBaseUrl = if ($config["API_BASE_URL"]) { $config["API_BASE_URL"] } else { "http://127.0.0.1:8080" }
$widgetId = $config["MSG91_WIDGET_ID"]
$widgetAuthToken = $config["MSG91_WIDGET_AUTH_TOKEN"]

if ([string]::IsNullOrWhiteSpace($widgetId) -or [string]::IsNullOrWhiteSpace($widgetAuthToken)) {
    Write-Error "MSG91_WIDGET_ID and MSG91_WIDGET_AUTH_TOKEN are required in apps/customer-app/.env"
}

$msg91Config = [ordered]@{
    MSG91_WIDGET_ID = $widgetId
    MSG91_WIDGET_AUTH_TOKEN = $widgetAuthToken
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

Write-Host "Starting Flutter with MSG91 widget credentials from .env ..."
& flutter @flutterArgs

Write-Host ""
Write-Host "Backend must be running: bun run dev (in backend/)"
