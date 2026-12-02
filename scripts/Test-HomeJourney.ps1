[CmdletBinding()]
param(
    [string]$BaseUrl = 'http://localhost:18091',

    [Parameter(Mandatory)]
    [string]$HandoffSecret
)

$ErrorActionPreference = 'Stop'
$tempDirectory = Join-Path ([IO.Path]::GetTempPath()) ("caldova-home-smoke-" + [Guid]::NewGuid())
$customerCookies = Join-Path $tempDirectory 'customer.cookies'
$adjusterCookies = Join-Path $tempDirectory 'adjuster.cookies'
$photo = Join-Path $tempDirectory 'claim-photo.png'

function Invoke-CurlText {
    param([string[]]$Arguments)

    $output = & curl.exe @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "curl failed with exit code $LASTEXITCODE."
    }
    return ($output -join "`n")
}

function Get-CsrfToken {
    param([string]$Html)

    $match = [regex]::Match($Html, 'name="_csrf"\s+value="([^"]+)"')
    if (-not $match.Success) {
        throw 'The response did not contain a CSRF token.'
    }
    return [Net.WebUtility]::HtmlDecode($match.Groups[1].Value)
}

function Assert-Contains {
    param(
        [string]$Content,
        [string]$Expected
    )

    if (-not $Content.Contains($Expected)) {
        $title = [regex]::Match($Content, '<title>([^<]+)</title>').Groups[1].Value
        $errors = [regex]::Matches($Content, 'class="error"[^>]*>([^<]+)<') |
            ForEach-Object { [Net.WebUtility]::HtmlDecode($_.Groups[1].Value.Trim()) } |
            Where-Object { $_ }
        throw "Expected '$Expected' was not found. Page='$title'. Errors='$($errors -join '; ')'."
    }
}

function Wait-ForHome {
    $deadline = (Get-Date).AddSeconds(90)
    while ((Get-Date) -lt $deadline) {
        & curl.exe --silent --fail --output NUL "$BaseUrl/actuator/health"
        if ($LASTEXITCODE -eq 0) {
            return
        }
        Start-Sleep -Seconds 2
    }
    throw "Caldova Home did not become healthy at $BaseUrl."
}

New-Item -ItemType Directory -Path $tempDirectory | Out-Null
try {
    Wait-ForHome

    $pngBytes = [Convert]::FromBase64String(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='
    )
    [IO.File]::WriteAllBytes($photo, $pngBytes)

    $customerToken = & "$PSScriptRoot\New-HomeHandoffToken.ps1" `
        -Persona CUSTOMER `
        -Secret $HandoffSecret
    $customerUrl = "$BaseUrl/handoff?token=$([Uri]::EscapeDataString($customerToken))"
    $policyPage = Invoke-CurlText @(
        '--fail-with-body', '--silent', '--show-error', '--location',
        '--cookie-jar', $customerCookies,
        $customerUrl
    )
    Assert-Contains $policyPage 'Find your home policy'

    $csrf = Get-CsrfToken $policyPage
    $policyDetails = Invoke-CurlText @(
        '--fail-with-body', '--silent', '--show-error',
        '--cookie', $customerCookies, '--cookie-jar', $customerCookies,
        '--data-urlencode', "_csrf=$csrf",
        '--data-urlencode', 'policyNumber=CH-20007842',
        "$BaseUrl/customer/policies"
    )
    Assert-Contains $policyDetails '1842 Aspen Ridge Drive'

    $claimForm = Invoke-CurlText @(
        '--fail-with-body', '--silent', '--show-error',
        '--cookie', $customerCookies, '--cookie-jar', $customerCookies,
        "$BaseUrl/customer/claims/new?policyNumber=CH-20007842"
    )
    $csrf = Get-CsrfToken $claimForm

    $reviewPage = Invoke-CurlText @(
        '--fail-with-body', '--silent', '--show-error', '--location',
        '--cookie', $customerCookies, '--cookie-jar', $customerCookies,
        '--form', "_csrf=$csrf",
        '--form', 'policyNumber=CH-20007842',
        '--form', 'incidentDate=2026-09-24',
        '--form', 'incidentLocation=Denver, Colorado',
        '--form', 'incidentDescription=A severe hailstorm damaged the insured home.',
        '--form', 'damagedAreas=Roof',
        '--form', 'damagedAreas=Upstairs hallway',
        '--form', 'damageDescription=Hail damaged roof shingles and cracked a skylight, allowing water to stain the upstairs hallway ceiling.',
        '--form', "photos=@$photo;type=image/png;filename=home-roof.png",
        '--form', "photos=@$photo;type=image/png;filename=home-skylight.png",
        '--form', "photos=@$photo;type=image/png;filename=home-hallway.png",
        "$BaseUrl/customer/claims/review"
    )
    Assert-Contains $reviewPage 'Review your claim'
    $csrf = Get-CsrfToken $reviewPage

    $confirmationPage = Invoke-CurlText @(
        '--fail-with-body', '--silent', '--show-error', '--location',
        '--cookie', $customerCookies, '--cookie-jar', $customerCookies,
        '--data-urlencode', "_csrf=$csrf",
        "$BaseUrl/customer/claims/submit"
    )
    Assert-Contains $confirmationPage 'Claim submitted'
    Assert-Contains $confirmationPage 'HOME-2026-000001'

    $adjusterToken = & "$PSScriptRoot\New-HomeHandoffToken.ps1" `
        -Persona ADJUSTER `
        -Secret $HandoffSecret
    $adjusterUrl = "$BaseUrl/handoff?token=$([Uri]::EscapeDataString($adjusterToken))"
    $queuePage = Invoke-CurlText @(
        '--fail-with-body', '--silent', '--show-error', '--location',
        '--cookie-jar', $adjusterCookies,
        $adjusterUrl
    )
    Assert-Contains $queuePage 'HOME-2026-000001'

    $detailsPage = Invoke-CurlText @(
        '--fail-with-body', '--silent', '--show-error',
        '--cookie', $adjusterCookies,
        "$BaseUrl/adjuster/claims/HOME-2026-000001"
    )
    Assert-Contains $detailsPage 'home-roof.png'

    $photoMatch = [regex]::Match(
        $detailsPage,
        '/adjuster/claims/HOME-2026-000001/photos/(\d+)'
    )
    if (-not $photoMatch.Success) {
        throw 'The adjuster claim page did not contain a protected photo URL.'
    }

    $photoStatus = Invoke-CurlText @(
        '--silent', '--output', 'NUL', '--write-out', '%{http_code}',
        '--cookie', $adjusterCookies,
        "$BaseUrl$($photoMatch.Value)"
    )
    if ($photoStatus -ne '200') {
        throw "Expected protected photo status 200 but received $photoStatus."
    }

    Write-Host 'Caldova Home golden journey passed.' -ForegroundColor Green
} finally {
    if (Test-Path -LiteralPath $tempDirectory) {
        [IO.Directory]::Delete($tempDirectory, $true)
    }
}
