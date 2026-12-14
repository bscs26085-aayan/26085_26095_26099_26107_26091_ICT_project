# Build Gridlock, then serve the static web app and API in the background.
$ErrorActionPreference = 'Stop'
trap {
    try {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show(
            "Gridlock could not start. $($_.Exception.Message)",
            'Gridlock background launcher'
        ) | Out-Null
    } catch { }
    exit 1
}

$projectRoot = $PSScriptRoot
Set-Location -LiteralPath $projectRoot
$backendRoot = Join-Path $projectRoot 'backend'
$logsRoot = Join-Path $backendRoot 'logs'
$pythonPath = Join-Path $backendRoot '.venv\Scripts\python.exe'
$statePath = Join-Path $backendRoot 'gridlock_background.json'
New-Item -ItemType Directory -Force -Path $logsRoot | Out-Null

function Test-WebApp([int]$Port) {
    try {
        $response = Invoke-WebRequest -Uri "http://127.0.0.1:$Port" -TimeoutSec 2
        return $response.StatusCode -eq 200 -and $response.Content.Contains('Gridlock')
    } catch {
        return $false
    }
}

function Get-OwnedProcess($Record) {
    if (-not $Record -or -not $Record.pid -or -not $Record.startTicks) { return $null }
    try {
        $process = Get-Process -Id ([int]$Record.pid) -ErrorAction Stop
        if ($process.StartTime.ToUniversalTime().Ticks -eq [long]$Record.startTicks) {
            return $process
        }
    } catch { }
    return $null
}

function Find-FreePort([int]$FirstPort, [int]$LastPort) {
    foreach ($candidate in $FirstPort..$LastPort) {
        $listener = $null
        try {
            $listener = [System.Net.Sockets.TcpListener]::new(
                [System.Net.IPAddress]::Loopback,
                $candidate
            )
            $listener.Start()
            $listener.Stop()
            return $candidate
        } catch {
            if ($listener) { $listener.Stop() }
        }
    }
    throw "No free web port found between $FirstPort and $LastPort."
}

# Reopen the page if this launcher already has a working background instance.
if (Test-Path -LiteralPath $statePath) {
    try {
        $savedState = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
        if ((Get-OwnedProcess $savedState.web) -and (Test-WebApp ([int]$savedState.port))) {
            Start-Process "http://127.0.0.1:$($savedState.port)"
            exit 0
        }
    } catch { }
    Remove-Item -LiteralPath $statePath -Force -ErrorAction SilentlyContinue
}

# Create the local Python environment and install its dependencies if needed.
if (-not (Test-Path -LiteralPath $pythonPath)) {
    python -m venv --without-pip (Join-Path $backendRoot '.venv')
    if ($LASTEXITCODE -ne 0) { throw 'Could not create the Python environment.' }
}
$pythonReady = $false
try {
    & $pythonPath -c 'import fastapi, uvicorn' 2>$null
    $pythonReady = $LASTEXITCODE -eq 0
} catch { }
if (-not $pythonReady) {
    python -m pip --python $pythonPath install -r (Join-Path $backendRoot 'requirements.txt')
    if ($LASTEXITCODE -ne 0) { throw 'Could not install the Python API packages.' }
}

# Reuse the API if present; otherwise start it hidden and retain its process ID.
$apiProcess = $null
try {
    $health = Invoke-RestMethod -Uri 'http://127.0.0.1:8000/api/health' -TimeoutSec 2
    if ($health.status -ne 'ok') { throw 'API health check failed.' }
} catch {
    $apiProcess = Start-Process -FilePath $pythonPath `
        -ArgumentList @('-m', 'uvicorn', 'main:app', '--host', '127.0.0.1', '--port', '8000') `
        -WorkingDirectory $backendRoot -WindowStyle Hidden `
        -RedirectStandardOutput (Join-Path $logsRoot 'api.log') `
        -RedirectStandardError (Join-Path $logsRoot 'api-error.log') -PassThru
    $apiReady = $false
    for ($attempt = 0; $attempt -lt 30; $attempt++) {
        Start-Sleep -Seconds 1
        try {
            $health = Invoke-RestMethod -Uri 'http://127.0.0.1:8000/api/health' -TimeoutSec 2
            if ($health.status -eq 'ok') { $apiReady = $true; break }
        } catch { }
    }
    if (-not $apiReady) { throw 'The Python API did not start. See backend\logs.' }
}

# Compile the current Dart code, including the logo, into a production web build.
$flutterCommand = Get-Command flutter -ErrorAction SilentlyContinue
$flutterPath = if ($flutterCommand) { $flutterCommand.Source } else { 'C:\flutter\bin\flutter.bat' }
if (-not (Test-Path -LiteralPath $flutterPath)) {
    throw 'Could not find Flutter. Make sure Flutter is installed in C:\flutter.'
}
$buildLog = Join-Path $logsRoot 'web-build.log'
# Flutter writes advisory messages to stderr (including its successful Wasm
# dry-run notice). Run the batch file through cmd so those messages are logged
# without PowerShell treating them as a terminating error.
$commandLine = '"' + $flutterPath + '" build web > "' + $buildLog + '" 2>&1'
& $env:ComSpec /d /s /c $commandLine
$buildExitCode = $LASTEXITCODE
if ($buildExitCode -ne 0) {
    throw "Flutter web build failed with exit code $buildExitCode. See backend\logs\web-build.log."
}

# Python serves the built files without relying on Flutter's interactive debug server.
$webPort = Find-FreePort 7357 7367
$webDirectory = Join-Path $projectRoot 'build\web'
if (-not (Test-Path -LiteralPath (Join-Path $webDirectory 'index.html'))) {
    throw 'The web build is missing. See backend\logs\web-build.log.'
}
$webProcess = Start-Process -FilePath $pythonPath `
    -ArgumentList @('-m', 'http.server', "$webPort", '--bind', '127.0.0.1', '--directory', $webDirectory) `
    -WorkingDirectory $projectRoot -WindowStyle Hidden `
    -RedirectStandardOutput (Join-Path $logsRoot 'web.log') `
    -RedirectStandardError (Join-Path $logsRoot 'web-error.log') -PassThru

$webReady = $false
for ($attempt = 0; $attempt -lt 30; $attempt++) {
    Start-Sleep -Seconds 1
    if (-not (Get-Process -Id $webProcess.Id -ErrorAction SilentlyContinue)) { break }
    if (Test-WebApp $webPort) { $webReady = $true; break }
}
if (-not $webReady) {
    & taskkill.exe /PID $webProcess.Id /T /F 2>$null | Out-Null
    throw 'The built web app did not start. See backend\logs\web-error.log.'
}

$webStartTicks = (Get-Process -Id $webProcess.Id).StartTime.ToUniversalTime().Ticks
$apiRecord = $null
if ($apiProcess) {
    $apiStartTicks = (Get-Process -Id $apiProcess.Id).StartTime.ToUniversalTime().Ticks
    $apiRecord = @{ pid = $apiProcess.Id; startTicks = $apiStartTicks }
}
$state = [ordered]@{
    port = $webPort
    web = @{ pid = $webProcess.Id; startTicks = $webStartTicks }
    api = $apiRecord
}
$state | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $statePath -Encoding UTF8
Start-Process "http://127.0.0.1:$webPort"
