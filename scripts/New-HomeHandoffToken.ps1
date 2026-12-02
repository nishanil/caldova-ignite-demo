[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('CUSTOMER', 'ADJUSTER')]
    [string]$Persona,

    [Parameter(Mandatory)]
    [string]$Secret,

    [ValidateRange(1, 300)]
    [int]$LifetimeSeconds = 120
)

$ErrorActionPreference = 'Stop'

if ([Text.Encoding]::UTF8.GetByteCount($Secret) -lt 32) {
    throw 'Secret must contain at least 32 bytes.'
}

$payload = [ordered]@{
    product = 'home'
    persona = $Persona
    customerId = if ($Persona -eq 'CUSTOMER') { 'HOME-CUST-7842' } else { $null }
    nonce = [Guid]::NewGuid().ToString()
    expiresAt = [DateTimeOffset]::UtcNow.AddSeconds($LifetimeSeconds).ToUnixTimeSeconds()
}

function ConvertTo-Base64Url {
    param([byte[]]$Bytes)

    return [Convert]::ToBase64String($Bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_')
}

$json = $payload | ConvertTo-Json -Compress
$encodedPayload = ConvertTo-Base64Url ([Text.Encoding]::UTF8.GetBytes($json))
$hmac = [Security.Cryptography.HMACSHA256]::new([Text.Encoding]::UTF8.GetBytes($Secret))
try {
    $signature = ConvertTo-Base64Url ($hmac.ComputeHash([Text.Encoding]::ASCII.GetBytes($encodedPayload)))
} finally {
    $hmac.Dispose()
}

"$encodedPayload.$signature"
