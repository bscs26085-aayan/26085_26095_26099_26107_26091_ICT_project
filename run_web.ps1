# Start the Python API, then serve the existing Flutter UI in a browser.
$ErrorActionPreference = 'Stop'
$projectRoot = $PSScriptRoot
$backendRoot = Join-Path $projectRoot 'backend'
$environmentPython = Join-Path $backendRoot '.venv\Scripts\python.exe'

if (-not (Test-Path -LiteralPath $environmentPython)) {
    python -m venv --without-pip (Join-Path $backendRoot '.venv')
}

python -m pip --python $environmentPython install -r (Join-Path $backendRoot 'requirements.txt')
if ($LASTEXITCODE -ne 0) { throw 'Could not install the Python API packages.' }

$apiIsRunning = $false
try {
    $health = Invoke-RestMethod -Uri 'http://127.0.0.1:8000/api/health' -TimeoutSec 2
    $apiIsRunning = $health.status -eq 'ok'
} catch { }

if (-not $apiIsRunning) {
    Start-Process -FilePath $environmentPython `
        -ArgumentList @('-m', 'uvicorn', 'main:app', '--host', '127.0.0.1', '--port', '8000') `
        -WorkingDirectory $backendRoot -WindowStyle Hidden
}

Write-Host 'Gridlock API: http://127.0.0.1:8000/docs'
Write-Host 'Gridlock web app: http://127.0.0.1:7357'
Write-Host 'Keep this window open. Press Ctrl+C to stop the Flutter web server.'
& flutter run -d web-server --web-hostname 127.0.0.1 --web-port 7357
