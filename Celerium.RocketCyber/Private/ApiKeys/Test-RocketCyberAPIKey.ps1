function Test-RocketCyberAPIKey {
<#
    .SYNOPSIS
        Test the RocketCyber API key

    .DESCRIPTION
        The Test-RocketCyberAPIKey cmdlet tests the base URI & API key that
        are defined by the Add-RocketCyberBaseURI & Add-RocketCyberAPIKey cmdlets

        Helpful when needing to validate general functionality or when using
        RMM deployment tools

        The test makes a single GET request to the /v3/account endpoint

        A 200 status code means the base URI & API key are valid. A 401 status code means
        the API key was not accepted

    .PARAMETER BaseUri
        Define the base URI for the RocketCyber API connection
        using RocketCyber's URI or a custom URI

        By default the value used is the one defined by the
        Add-RocketCyberBaseURI function

    .EXAMPLE
        Test-RocketCyberAPIKey

        Tests the base URI & API key that are defined by the
        Add-RocketCyberBaseURI & Add-RocketCyberAPIKey cmdlets

        The default full test uri is:
            https://api-us.rocketcyber.com/v3/account

    .EXAMPLE
        Test-RocketCyberAPIKey -BaseUri https://myapi.gateway.celerium.org

        Tests the defined base URI & the API key that was defined by
        the Add-RocketCyberAPIKey cmdlet

        The full test uri in this example is:
            https://myapi.gateway.celerium.org/v3/account

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Test-RocketCyberAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Test')]
    [Alias('Test-RCApiKey')]
    Param (
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$BaseUri = $RocketCyberModuleBaseUri
    )

    begin { $ResourceUri = '/v3/account' }

    process {

        $ApiKey = Get-RocketCyberAPIKey -AsPlainText -WarningAction SilentlyContinue

        if ([bool]$BaseUri -eq $false -or [bool]$ApiKey -eq $false) {
            Write-Error "The BaseUri and or API key are not set. Please run the Add-RocketCyberAPIKey & Add-RocketCyberBaseURI cmdlets before running this function"
            return
        }

        $TargetUri = $BaseUri.TrimEnd('/') + $ResourceUri
        Write-Verbose "Testing API key against [ $TargetUri ]"

        # Windows PowerShell does not always negotiate TLS 1.2 by default
        if ($PSEdition -eq 'Desktop') {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        }

        try {

            $Headers = @{
                'Authorization' = "Bearer $ApiKey"
                'Accept'        = 'application/json'
            }

            $Parameters = @{
                'Method'            = 'GET'
                'Uri'               = $TargetUri
                'Headers'           = $Headers
                'UserAgent'         = $RocketCyberModuleUserAgent
                'UseBasicParsing'   = $true
            }

            $RestOutput = Invoke-WebRequest @Parameters -ErrorAction Stop

        }
        catch {

            # Windows PowerShell exposes StatusDescription, PowerShell Core exposes ReasonPhrase
            $Description = if ($PSEdition -eq 'Desktop') { $_.Exception.Response.StatusDescription } else { $_.Exception.Response.ReasonPhrase }

            [PSCustomObject]@{
                Method              = 'GET'
                StatusCode          = [int]$_.Exception.Response.StatusCode
                StatusDescription   = $Description
                Message             = $_.Exception.Message
                URI                 = $TargetUri
            }

        }
        finally {
            $Headers    = $null
            $Parameters = $null
            $ApiKey     = $null
        }

        if ($RestOutput) {

            [PSCustomObject]@{
                StatusCode          = [int]$RestOutput.StatusCode
                StatusDescription   = $RestOutput.StatusDescription
                URI                 = $TargetUri
            }

        }

    }

    end {}

}
