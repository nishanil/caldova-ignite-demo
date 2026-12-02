[CmdletBinding()]
param(
    [int]$AutoPort = 18090,

    [switch]$InitializeFreshDatabases,

    [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$composeFile = Join-Path $repoRoot 'compose\linux\compose.yml'
. (Join-Path $PSScriptRoot 'Resolve-CaldovaRepositories.ps1')
$applicationRepos = Resolve-CaldovaRepositories
$autoSolution = Join-Path $applicationRepos.AutoRepo 'apps\auto\Caldova.Auto.sln'
$autoWebRoot = Join-Path $applicationRepos.AutoRepo 'apps\auto\src\Caldova.Auto'
$homeBuildContext = Join-Path $applicationRepos.HomeRepo 'apps\home'
$stateRoot = Join-Path $repoRoot '.local\ignite-demo'
$photoRoot = Join-Path $stateRoot 'AutoPhotos'
$pidFile = Join-Path $stateRoot 'auto-iisexpress.pid'
$stdoutLog = Join-Path $stateRoot 'auto-iisexpress.stdout.log'
$stderrLog = Join-Path $stateRoot 'auto-iisexpress.stderr.log'
$autoUrl = "http://localhost:$AutoPort"

function Invoke-NativeCommand {
    param(
        [Parameter(Mandatory)]
        [scriptblock]$Command,

        [Parameter(Mandatory)]
        [string]$FailureMessage
    )

    & $Command
    if ($LASTEXITCODE -ne 0) {
        throw $FailureMessage
    }
}

function Resolve-MSBuild {
    $onPath = Get-Command 'MSBuild.exe' -ErrorAction SilentlyContinue
    if ($null -ne $onPath) {
        return $onPath.Source
    }

    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (-not (Test-Path $vswhere)) {
        throw 'Visual Studio 2022 with the ASP.NET and web development workload is required.'
    }

    $installationPath = & $vswhere -latest -products * `
        -requires Microsoft.Component.MSBuild `
        -property installationPath
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($installationPath)) {
        throw 'Visual Studio MSBuild was not found.'
    }

    $msbuild = Join-Path $installationPath 'MSBuild\Current\Bin\MSBuild.exe'
    if (-not (Test-Path $msbuild)) {
        throw "MSBuild was not found at '$msbuild'."
    }

    return $msbuild
}

function Resolve-IISExpress {
    $candidates = @(
        (Join-Path $env:ProgramFiles 'IIS Express\iisexpress.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'IIS Express\iisexpress.exe')
    )

    foreach ($candidate in $candidates) {
        if (Test-Path $candidate) {
            return $candidate
        }
    }

    throw 'IIS Express is required. Install it through the Visual Studio ASP.NET and web development workload.'
}

function Wait-ForHealthyHome {
    $deadline = (Get-Date).AddMinutes(10)
    while ((Get-Date) -lt $deadline) {
        $health = docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' caldova-ignite-home-web 2>$null
        if ($LASTEXITCODE -eq 0 -and $health -eq 'healthy') {
            return
        }

        if ($health -eq 'unhealthy' -or $health -eq 'exited') {
            docker logs --tail 100 caldova-ignite-home-web
            throw "Caldova Home entered state '$health'."
        }

        Start-Sleep -Seconds 5
    }

    docker logs --tail 100 caldova-ignite-home-web
    throw 'Timed out waiting for Caldova Home to become healthy.'
}

function Test-AutoReady {
    try {
        $response = Invoke-WebRequest -Uri "$autoUrl/Account/Login" -UseBasicParsing -TimeoutSec 5
        return $response.StatusCode -eq 200 -and $response.Content -match 'Caldova Auto'
    }
    catch {
        return $false
    }
}

function Stop-TrackedAutoProcess {
    if (-not (Test-Path $pidFile)) {
        if (Test-AutoReady) {
            throw "Caldova Auto is already using port $AutoPort but was not started by this launcher."
        }
        return
    }

    $trackedProcessId = 0
    if (-not [int]::TryParse((Get-Content $pidFile -Raw).Trim(), [ref]$trackedProcessId)) {
        throw "The IIS Express PID file '$pidFile' is invalid."
    }

    $process = Get-Process -Id $trackedProcessId -ErrorAction SilentlyContinue
    if ($null -ne $process) {
        if ($process.ProcessName -ne 'iisexpress') {
            throw "PID $trackedProcessId no longer belongs to IIS Express. Remove '$pidFile' after verifying the process."
        }
        $commandLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $trackedProcessId").CommandLine
        if ($commandLine -notlike "*$autoWebRoot*") {
            throw "PID $trackedProcessId does not belong to this recording checkout."
        }
        Stop-Process -Id $trackedProcessId
        $process.WaitForExit(10000)
    }

    Remove-Item -LiteralPath $pidFile
}

if ([string]::IsNullOrWhiteSpace($env:AUTO_SQL_SA_PASSWORD)) {
    throw 'Set AUTO_SQL_SA_PASSWORD before running this script.'
}
if ([string]::IsNullOrWhiteSpace($env:CALDOVA_DEMO_PASSWORD)) {
    throw 'CALDOVA_DEMO_PASSWORD is required; run New-DemoEnvironment.ps1.'
}
if ([string]::IsNullOrWhiteSpace($env:HOME_ORACLE_PASSWORD)) {
    throw 'Set HOME_ORACLE_PASSWORD before running this script.'
}
if ([Text.Encoding]::UTF8.GetByteCount($env:HOME_ORACLE_PASSWORD) -gt 30) {
    throw 'HOME_ORACLE_PASSWORD must be no more than 30 UTF-8 bytes for Oracle XE 21c.'
}
if ([string]::IsNullOrWhiteSpace($env:CALDOVA_HANDOFF_SECRET) -or $env:CALDOVA_HANDOFF_SECRET.Length -lt 32) {
    throw 'Set CALDOVA_HANDOFF_SECRET to at least 32 characters before running this script.'
}

$dockerOs = docker info --format '{{.OSType}}' 2>$null
if ($LASTEXITCODE -ne 0) {
    throw 'Docker Desktop is not available.'
}
if ($dockerOs -ne 'linux') {
    throw "Docker Desktop must use Linux containers. Current engine: '$dockerOs'."
}

$msbuild = Resolve-MSBuild
$iisExpress = Resolve-IISExpress
Stop-TrackedAutoProcess

$env:CALDOVA_PORTAL_BASE_URL = $autoUrl

if ($InitializeFreshDatabases) {
    & (Join-Path $PSScriptRoot 'Initialize-LegacyDatabases.ps1') -ConfirmRecordingReset
    if (Test-Path $photoRoot) {
        Remove-Item -LiteralPath $photoRoot -Recurse -Force
    }
}
else {
    Invoke-NativeCommand {
        docker compose -p caldova-ignite-demo -f $composeFile up -d --wait --wait-timeout 600 auto-sql home-oracle
    } 'Failed to start the legacy database containers.'
}

Invoke-NativeCommand {
    docker build --tag caldova/home-legacy:ignite-demo $homeBuildContext
} 'Failed to build Caldova Home.'
Invoke-NativeCommand {
    docker compose -p caldova-ignite-demo -f $composeFile up -d --no-build home-web
} 'Failed to start Caldova Home.'
Wait-ForHealthyHome

Invoke-NativeCommand {
    & $msbuild $autoSolution `
        /t:Restore `
        /p:RestorePackagesConfig=true `
        /p:Configuration=Debug `
        /m `
        /nologo
} 'Failed to restore Caldova Auto packages.'

Invoke-NativeCommand {
    & $msbuild $autoSolution `
        /t:Build `
        /p:Configuration=Debug `
        /p:MvcBuildViews=false `
        /m `
        /nologo
} 'Failed to build Caldova Auto.'

New-Item -ItemType Directory -Path $photoRoot -Force | Out-Null

$connectionString = New-Object System.Data.SqlClient.SqlConnectionStringBuilder
$connectionString['Data Source'] = '127.0.0.1,11434'
$connectionString['Initial Catalog'] = 'CaldovaAuto'
$connectionString['User ID'] = 'sa'
$connectionString['Password'] = $env:AUTO_SQL_SA_PASSWORD
$connectionString['Integrated Security'] = $false
$connectionString['Encrypt'] = $false
$connectionString['TrustServerCertificate'] = $true

$env:AUTO_DB_CONNECTION_STRING = $connectionString.ConnectionString
$env:AUTO_PHOTO_ROOT = $photoRoot
$env:HOME_PORTAL_BASE_URL = 'http://localhost:18091'

New-Item -ItemType Directory -Path $stateRoot -Force | Out-Null

if (-not (Test-AutoReady)) {
    $process = Start-Process -FilePath $iisExpress `
        -ArgumentList "/path:`"$autoWebRoot`" /port:$AutoPort" `
        -RedirectStandardOutput $stdoutLog `
        -RedirectStandardError $stderrLog `
        -PassThru
    Set-Content -Path $pidFile -Value $process.Id -Encoding Ascii

    $deadline = (Get-Date).AddMinutes(2)
    while ((Get-Date) -lt $deadline -and -not (Test-AutoReady)) {
        if ($process.HasExited) {
            $details = if (Test-Path $stderrLog) { Get-Content $stderrLog -Raw } else { '' }
            throw "IIS Express exited before Caldova Auto became ready. $details"
        }
        Start-Sleep -Seconds 2
    }

    if (-not (Test-AutoReady)) {
        throw "Timed out waiting for Caldova Auto. Review '$stderrLog'."
    }
}

if (-not $NoBrowser) {
    Start-Process $autoUrl
}

Write-Host ''
Write-Host 'Caldova legacy demo is ready.' -ForegroundColor Green
Write-Host "Caldova Auto: $autoUrl"
Write-Host 'Caldova Home: http://localhost:18091 (signed handoff required)'
Write-Host "Auto runtime files: $stateRoot"
Write-Host 'Run .\scripts\Stop-CaldovaDemo.ps1 when finished.'
