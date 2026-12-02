$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$environmentFile = Join-Path $root '.local\environment.json'
if (-not (Test-Path -LiteralPath $environmentFile)) {
    throw 'Run .\scripts\New-DemoEnvironment.ps1 once before using the demo.'
}
$settings = Get-Content -LiteralPath $environmentFile -Raw | ConvertFrom-Json
foreach ($name in @('AUTO_SQL_SA_PASSWORD', 'HOME_ORACLE_PASSWORD', 'CALDOVA_HANDOFF_SECRET', 'CALDOVA_DEMO_PASSWORD', 'POSTGRES_PASSWORD')) {
    $value = $settings.$name
    if ([string]::IsNullOrWhiteSpace($value)) { throw "Local environment is missing $name." }
    [Environment]::SetEnvironmentVariable($name, $value, 'Process')
}
