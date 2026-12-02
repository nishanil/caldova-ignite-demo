[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Use-DemoEnvironment.ps1')
$root = Split-Path -Parent $PSScriptRoot
foreach ($database in @('AssetManager', 'CaldovaAuto')) {
    $builder = [System.Data.SqlClient.SqlConnectionStringBuilder]::new()
    $builder['Data Source'] = '127.0.0.1,11434'
    $builder['Initial Catalog'] = $database
    $builder['User ID'] = 'sa'
    $builder['Password'] = $env:AUTO_SQL_SA_PASSWORD
    $builder['Encrypt'] = $true
    $builder['TrustServerCertificate'] = $true
    @{ action = 'Assess'; sqlConnectionStrings = @($builder.ConnectionString) } |
        ConvertTo-Json | Set-Content -LiteralPath (Join-Path $root ".local\assessment-$database.json") -Encoding utf8
    $builder.Clear()
}
Write-Host 'Wrote database-scoped, ignored SQL assessment configurations; do not display or share them.'
