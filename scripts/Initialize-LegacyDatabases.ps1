[CmdletBinding()]
param([switch]$ConfirmRecordingReset)

$ErrorActionPreference = 'Stop'
if (-not $ConfirmRecordingReset) {
    throw 'This resets recording fixtures. Pass -ConfirmRecordingReset only for the isolated recording instance.'
}
$repoRoot = Split-Path -Parent $PSScriptRoot
$composeFile = Join-Path $repoRoot 'compose\linux\compose.yml'
. (Join-Path $PSScriptRoot 'Resolve-CaldovaRepositories.ps1')
$null = Resolve-CaldovaRepositories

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

function Wait-ForHealthyContainer {
    param(
        [Parameter(Mandatory)]
        [string]$ContainerName,

        [int]$TimeoutSeconds = 600
    )

    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        $status = docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' $ContainerName 2>$null
        if ($LASTEXITCODE -eq 0 -and $status -eq 'healthy') {
            return
        }

        if ($status -eq 'unhealthy' -or $status -eq 'exited') {
            docker logs --tail 100 $ContainerName
            throw "Container '$ContainerName' entered state '$status'."
        }

        Start-Sleep -Seconds 5
    }

    docker logs --tail 100 $ContainerName
    throw "Timed out waiting for container '$ContainerName' to become healthy."
}

if ([string]::IsNullOrWhiteSpace($env:AUTO_SQL_SA_PASSWORD)) {
    throw 'Set AUTO_SQL_SA_PASSWORD before running this script.'
}

if ([string]::IsNullOrWhiteSpace($env:HOME_ORACLE_PASSWORD)) {
    throw 'Set HOME_ORACLE_PASSWORD before running this script.'
}
if ([Text.Encoding]::UTF8.GetByteCount($env:HOME_ORACLE_PASSWORD) -gt 30) {
    throw 'HOME_ORACLE_PASSWORD must be no more than 30 UTF-8 bytes for Oracle XE 21c.'
}

if ([string]::IsNullOrWhiteSpace($env:CALDOVA_HANDOFF_SECRET) -or $env:CALDOVA_HANDOFF_SECRET.Length -lt 32) {
    throw 'Set a recording-only CALDOVA_HANDOFF_SECRET of at least 32 characters.'
}

Invoke-NativeCommand {
    docker info --format '{{.OSType}}'
} 'Docker is not available.'

Invoke-NativeCommand {
    docker compose -p caldova-ignite-demo -f $composeFile up -d auto-sql home-oracle
} 'Failed to start the legacy database containers.'

Wait-ForHealthyContainer -ContainerName 'caldova-ignite-auto-sql'
Wait-ForHealthyContainer -ContainerName 'caldova-ignite-home-oracle'

$sqlCommand = @'
set -eu
SQLCMD="$(command -v sqlcmd || true)"
if [ -z "$SQLCMD" ] && [ -x /opt/mssql-tools18/bin/sqlcmd ]; then SQLCMD=/opt/mssql-tools18/bin/sqlcmd; fi
if [ -z "$SQLCMD" ] && [ -x /opt/mssql-tools/bin/sqlcmd ]; then SQLCMD=/opt/mssql-tools/bin/sqlcmd; fi
if [ -z "$SQLCMD" ]; then echo "sqlcmd was not found" >&2; exit 1; fi
"$SQLCMD" -C -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -d master -b -Q "IF DB_ID('CaldovaAuto') IS NULL CREATE DATABASE CaldovaAuto"
cd /scripts
for script in 001-schema.sql 002-seed.sql 003-routines.sql validate.sql test-submit-claim.sql; do
  "$SQLCMD" -C -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -d CaldovaAuto -b -i "$script"
done
"$SQLCMD" -C -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -d CaldovaAuto -b -i reset.sql
"$SQLCMD" -C -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -d CaldovaAuto -b -i validate.sql
'@
$sqlCommand = $sqlCommand -replace "`r`n", "`n"

Invoke-NativeCommand {
    docker exec caldova-ignite-auto-sql bash -lc $sqlCommand
} 'SQL Server initialization or contract tests failed.'

$oracleCommand = @'
set -eu
cd /scripts
escaped_password=${APP_USER_PASSWORD//\"/\"\"}
user_count=$(sqlplus -s / as sysdba <<SQL
SET HEADING OFF FEEDBACK OFF PAGESIZE 0 VERIFY OFF ECHO OFF
ALTER SESSION SET CONTAINER = XEPDB1;
SELECT COUNT(*) FROM DBA_USERS WHERE USERNAME = 'CALDOVA_HOME';
EXIT
SQL
)
user_count=$(printf '%s' "$user_count" | tr -d '[:space:]')
if [ "$user_count" = "0" ]; then
  user_command="CREATE USER CALDOVA_HOME IDENTIFIED BY \"$escaped_password\""
else
  user_command="ALTER USER CALDOVA_HOME IDENTIFIED BY \"$escaped_password\" ACCOUNT UNLOCK"
fi
sqlplus -s / as sysdba <<SQL
WHENEVER SQLERROR EXIT SQL.SQLCODE
ALTER SESSION SET CONTAINER = XEPDB1;
$user_command;
GRANT CREATE SESSION, CREATE TABLE, CREATE SEQUENCE, CREATE PROCEDURE TO CALDOVA_HOME;
ALTER USER CALDOVA_HOME QUOTA UNLIMITED ON USERS;
EXIT
SQL
for script in 001-schema.sql 002-seed.sql 003-routines.sql validate.sql test-submit-claim.sql; do
  sqlplus -s /nolog <<SQL
WHENEVER SQLERROR EXIT SQL.SQLCODE
CONNECT CALDOVA_HOME/"$escaped_password"@//localhost:1521/XEPDB1
SET DEFINE OFF
SET SERVEROUTPUT ON
@"$script"
EXIT
SQL
done
for script in reset.sql validate.sql; do
  sqlplus -s /nolog <<SQL
WHENEVER SQLERROR EXIT SQL.SQLCODE
CONNECT CALDOVA_HOME/"$escaped_password"@//localhost:1521/XEPDB1
SET DEFINE OFF
SET SERVEROUTPUT ON
@"$script"
EXIT
SQL
done
'@
$oracleCommand = $oracleCommand -replace "`r`n", "`n"

Invoke-NativeCommand {
    docker exec caldova-ignite-home-oracle bash -lc $oracleCommand
} 'Oracle initialization or contract tests failed.'

Write-Host 'Both legacy database contracts passed.' -ForegroundColor Green
