$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'Use-DemoEnvironment.ps1')
function Resolve-CaldovaRepositories {
    return @{ AutoRepo = $repoRoot; HomeRepo = $repoRoot }
}
