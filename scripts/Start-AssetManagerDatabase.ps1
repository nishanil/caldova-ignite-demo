[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Use-DemoEnvironment.ps1')
$root = Split-Path -Parent $PSScriptRoot
docker compose -p caldova-ignite-demo -f (Join-Path $root 'compose\linux\compose.yml') up -d --wait auto-sql
if ($LASTEXITCODE -ne 0) { throw 'Could not start the dedicated SQL Server fixture.' }
$command = @'
set -eu
SQLCMD=/opt/mssql-tools18/bin/sqlcmd
if [ ! -x "$SQLCMD" ]; then SQLCMD=/opt/mssql-tools/bin/sqlcmd; fi
export SQLCMDPASSWORD="$MSSQL_SA_PASSWORD"
exists=$("$SQLCMD" -C -S localhost -U sa -b -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name='AssetManager'")
if [ "$exists" = "0" ]; then
  "$SQLCMD" -C -S localhost -U sa -b -Q "CREATE DATABASE AssetManager"
  "$SQLCMD" -C -S localhost -U sa -b -d AssetManager -i /asset/Migrations/0001_20170912-1438_karlriss.sql
  "$SQLCMD" -C -S localhost -U sa -b -d AssetManager -i /asset/Post-Deployment/01_Finalize_Deployment.sql
fi
"$SQLCMD" -C -S localhost -U sa -b -d AssetManager -Q "
IF (SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped=0)<>13
 OR (SELECT COUNT(*) FROM dbo.Categories)<>5
 OR (SELECT COUNT(*) FROM dbo.Products)<>18
 OR (SELECT COUNT(*) FROM dbo.Stores)<>20
 THROW 50121, 'AssetManager fixture contract failed; reset only the dedicated demo volume.', 1;
SELECT 'PASS: 13 tables, 5 categories, 18 products, 20 stores' AS Fixture;"
'@
docker exec caldova-ignite-auto-sql bash -lc ($command -replace "`r`n", "`n")
if ($LASTEXITCODE -ne 0) { throw 'AssetManager fixture initialization or contract failed.' }
& (Join-Path $PSScriptRoot 'New-DatabaseAssessmentConfig.ps1')
