[CmdletBinding()]
param([string]$BaseUrl = 'http://localhost:18090')
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Use-DemoEnvironment.ps1')
function Get-FormToken([string]$Html) {
    $match = [regex]::Match($Html, 'name="__RequestVerificationToken"[^>]*value="([^"]+)"')
    if (-not $match.Success) { throw 'MVC anti-forgery token was not found.' }
    return [Net.WebUtility]::HtmlDecode($match.Groups[1].Value)
}
function Assert-Page([string]$Html, [string]$Text) {
    if (-not $Html.Contains($Text)) { throw "Journey page did not contain '$Text'." }
}
function Login-Persona([string]$Persona) {
    $session = [Microsoft.PowerShell.Commands.WebRequestSession]::new()
    $page = Invoke-WebRequest "$BaseUrl/Account/Login" -WebSession $session
    $body = @{
        __RequestVerificationToken = Get-FormToken $page.Content
        Username = $Persona
        Password = $env:CALDOVA_DEMO_PASSWORD
    }
    $portal = Invoke-WebRequest "$BaseUrl/Account/Login" -Method Post -Body $body -WebSession $session
    Assert-Page $portal.Content 'SelectProduct'
    return $session
}
$multipart = [System.Net.Http.MultipartFormDataContent]::new()
try {
    $customer = Login-Persona 'customer'
    $handoff = Invoke-WebRequest "$BaseUrl/Portal/Home" -WebSession $customer
    Assert-Page $handoff.Content 'Find your home policy'
    $policy = Invoke-WebRequest "$BaseUrl/AutoClaims/Policy" -WebSession $customer
    $policy = Invoke-WebRequest "$BaseUrl/AutoClaims/Policy" -Method Post -WebSession $customer -Body @{
        __RequestVerificationToken = Get-FormToken $policy.Content
        PolicyNumber = 'CA-10004567'
    }
    Assert-Page $policy.Content 'Outback'
    $form = Invoke-WebRequest "$BaseUrl/AutoClaims/New?policyNumber=CA-10004567" -WebSession $customer
    $fields = @{
        __RequestVerificationToken = Get-FormToken $form.Content
        PolicyNumber = 'CA-10004567'
        IncidentDate = '2026-09-24'
        IncidentLocation = 'Synthetic demo parking area'
        IncidentDescription = 'Synthetic hail damage for the local demo.'
        DamageDescription = 'Synthetic dents in hood.'
    }
    foreach ($name in $fields.Keys) {
        $multipart.Add([System.Net.Http.StringContent]::new($fields[$name]), $name)
    }
    $imageContent = [System.Net.Http.ByteArrayContent]::new([Convert]::FromBase64String(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='))
    $imageContent.Headers.ContentType = [System.Net.Http.Headers.MediaTypeHeaderValue]::new('image/png')
    $multipart.Add($imageContent, 'photos', 'auto-test.png')
    $review = Invoke-WebRequest "$BaseUrl/AutoClaims/Review" -Method Post -WebSession $customer -Body $multipart
    $confirmation = Invoke-WebRequest "$BaseUrl/AutoClaims/Submit" -Method Post -WebSession $customer -Body @{
        __RequestVerificationToken = Get-FormToken $review.Content
    }
    $claim = [regex]::Match($confirmation.Content, 'AUTO-\d{4}-\d{6}').Value
    if (-not $claim) { throw 'Auto claim submission returned no claim number.' }
    $adjuster = Login-Persona 'adjuster'
    $handoff = Invoke-WebRequest "$BaseUrl/Portal/Home" -WebSession $adjuster
    Assert-Page $handoff.Content 'HOME-2026-000001'
    $queue = Invoke-WebRequest "$BaseUrl/Adjuster/Index" -WebSession $adjuster
    Assert-Page $queue.Content $claim
    $details = Invoke-WebRequest "$BaseUrl/Adjuster/Claim/$claim" -WebSession $adjuster
    $photoUrl = [regex]::Match($details.Content, '/Adjuster/Photo\?[^"]+').Value
    if (-not $photoUrl) { throw 'Auto adjuster page has no protected photo link.' }
    $image = Invoke-WebRequest ($BaseUrl + [Net.WebUtility]::HtmlDecode($photoUrl)) -WebSession $adjuster
    if ($image.StatusCode -ne 200 -or $image.Headers.'Content-Type' -notmatch 'image/') {
        throw 'Auto protected photo was not returned.'
    }
    foreach ($status in @('In Review', 'Approved')) {
        $details = Invoke-WebRequest "$BaseUrl/Adjuster/Transition" -Method Post -WebSession $adjuster -Body @{
            __RequestVerificationToken = Get-FormToken $details.Content
            id = $claim
            targetStatus = $status
            note = 'Synthetic local journey verification.'
        }
        Assert-Page $details.Content "Claim status updated to $status."
    }
    Write-Host 'PASS: Auto customer/adjuster login, both signed Home handoffs, policy, submit, protected photo and approval.'
} finally {
    $multipart.Dispose()
}
