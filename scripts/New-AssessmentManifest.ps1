[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$manifest = Get-Content -LiteralPath (Join-Path $root 'repos.template.json') -Raw | ConvertFrom-Json
foreach ($repo in $manifest.repos) {
    $repo.path = (Resolve-Path -LiteralPath (Join-Path $root $repo.path)).Path
}
$manifest.apps[0].output.path = Join-Path $root 'reports\portfolio'
New-Item -ItemType Directory -Path (Join-Path $root '.local') -Force | Out-Null
$manifest | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $root '.local\repos.json') -Encoding utf8
Write-Host 'Generated .local\repos.json with thirteen absolute paths.'
