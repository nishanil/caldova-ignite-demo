[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw 'This runtime setup requires Windows.' }
$root = Split-Path -Parent $PSScriptRoot
$directory = Join-Path $root '.local'
$path = Join-Path $directory 'environment.json'
if (Test-Path -LiteralPath $path) { throw 'Environment already exists. Reuse it; changing passwords does not update database volumes.' }
New-Item -ItemType Directory -Path $directory -Force | Out-Null
$identity = [Security.Principal.WindowsIdentity]::GetCurrent().User
$acl = [Security.AccessControl.DirectorySecurity]::new()
$acl.SetOwner($identity)
$acl.SetAccessRuleProtection($true, $false)
$acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
    $identity, 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow'))
Set-Acl -LiteralPath $directory -AclObject $acl
function New-LocalPassword {
    $bytes = [byte[]]::new(12)
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
    return 'Aa9!' + [BitConverter]::ToString($bytes).Replace('-', '')
}
$settings = [ordered]@{}
foreach ($name in @('AUTO_SQL_SA_PASSWORD', 'HOME_ORACLE_PASSWORD', 'CALDOVA_DEMO_PASSWORD', 'POSTGRES_PASSWORD')) {
    $settings[$name] = New-LocalPassword
}
$settings.CALDOVA_HANDOFF_SECRET = (New-LocalPassword) + (New-LocalPassword)
$settings | ConvertTo-Json | Set-Content -LiteralPath $path -Encoding utf8
Write-Host 'Generated credentials in ignored .local\environment.json (current-user ACL). Do not share that directory.'
