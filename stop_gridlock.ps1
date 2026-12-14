# Stop only the background processes started by start_gridlock_background.ps1.
$ErrorActionPreference = 'Stop'
$statePath = Join-Path $PSScriptRoot 'backend\gridlock_background.json'
if (-not (Test-Path -LiteralPath $statePath)) {
    Write-Host 'No Gridlock background instance is recorded.'
    exit 0
}

try {
    $state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
} catch {
    throw 'Could not read the Gridlock background state file.'
}

foreach ($record in @($state.web, $state.api)) {
    if (-not $record -or -not $record.pid -or -not $record.startTicks) { continue }
    try {
        $process = Get-Process -Id ([int]$record.pid) -ErrorAction Stop
        if ($process.StartTime.ToUniversalTime().Ticks -eq [long]$record.startTicks) {
            & taskkill.exe /PID $process.Id /T /F 2>$null | Out-Null
        }
    } catch { }
}
Remove-Item -LiteralPath $statePath -Force
Write-Host 'Gridlock background services stopped.'
