[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Use-DemoEnvironment.ps1')
$root = Split-Path -Parent $PSScriptRoot
$ddl = Join-Path $root 'demos\pgsql\ddl'
$containerId = $null
try {
    $containerId = docker run -d --name caldova-ignite-pgsql --env POSTGRES_PASSWORD `
        --mount "type=bind,source=$ddl,target=/ddl,readonly" `
        --tmpfs /var/lib/postgresql/data postgres:16.15
    if ($LASTEXITCODE -ne 0) {
        $containerId = $null
        throw 'Could not create isolated PostgreSQL container. Do not remove an existing container you do not own.'
    }
    $deadline = (Get-Date).AddMinutes(2)
    do {
        docker exec $containerId pg_isready -U postgres *> $null
        if ($LASTEXITCODE -eq 0) { break }
        Start-Sleep -Seconds 2
    } while ((Get-Date) -lt $deadline)
    if ($LASTEXITCODE -ne 0) { throw 'PostgreSQL readiness timed out.' }
    foreach ($file in @('install.sql', 'seed.sql', 'validate.sql', 'validate_seed.sql', 'test_routines.sql')) {
        docker exec $containerId psql -X -U postgres --set=ON_ERROR_STOP=1 --file="/ddl/$file"
        if ($LASTEXITCODE -ne 0) { throw "PostgreSQL DDL contract failed: $file" }
    }
    Write-Host 'PASS: PostgreSQL schema, fixture and procedure contracts.'
} finally {
    if ($containerId) {
        docker rm -f $containerId | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Failed to clean up owned PostgreSQL container $containerId." }
    }
}
