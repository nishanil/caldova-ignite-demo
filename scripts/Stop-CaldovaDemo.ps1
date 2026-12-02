[CmdletBinding()]
param(
    [switch]$KeepDatabasesRunning
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$composeFile = Join-Path $repoRoot 'compose\linux\compose.yml'
$pidFile = Join-Path $repoRoot '.local\ignite-demo\auto-iisexpress.pid'
. (Join-Path $PSScriptRoot 'Resolve-CaldovaRepositories.ps1')
$null = Resolve-CaldovaRepositories

if (Test-Path $pidFile) {
    $autoProcessId = 0
    if (-not [int]::TryParse((Get-Content $pidFile -Raw).Trim(), [ref]$autoProcessId)) {
        throw "The IIS Express PID file '$pidFile' is invalid."
    }

    $process = Get-Process -Id $autoProcessId -ErrorAction SilentlyContinue
    if ($null -ne $process) {
        if ($process.ProcessName -ne 'iisexpress') {
            throw "PID $autoProcessId no longer belongs to IIS Express. Remove '$pidFile' after verifying the process."
        }
        $autoWebRoot = Join-Path $repoRoot 'apps\auto\src\Caldova.Auto'
        $commandLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $autoProcessId").CommandLine
        if ($commandLine -notlike "*$autoWebRoot*") {
            throw "PID $autoProcessId does not belong to this recording checkout."
        }
        Stop-Process -Id $autoProcessId
    }
    Remove-Item -LiteralPath $pidFile
}

if ($KeepDatabasesRunning) {
    docker compose -p caldova-ignite-demo -f $composeFile stop home-web
}
else {
    docker compose -p caldova-ignite-demo -f $composeFile stop
}
if ($LASTEXITCODE -ne 0) {
    throw 'Failed to stop the Linux containers.'
}

Write-Host 'Caldova legacy demo has stopped.' -ForegroundColor Green
