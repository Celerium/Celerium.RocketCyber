function Add-RocketCyberBaseURI {
<#
    .SYNOPSIS
        Sets the base URI for the RocketCyber API connection

    .DESCRIPTION
        The Add-RocketCyberBaseURI cmdlet sets the base URI which is used
        to construct the full URI for all API calls

        Only the scheme and host of the URL are kept, the API version & paths such as
        /v3/agents are added by each function. This means an older base URI
        such as https://api-us.rocketcyber.com/v3 is also accepted

    .PARAMETER BaseURI
        Sets the base URI for the RocketCyber API connection

        The URL must use https

        Default value: https://api-us.rocketcyber.com

    .PARAMETER DataCenter
        Defines the data center to use, which sets a predefined base URI

        Allowed values:
        'US', 'EU'

        US = https://api-us.rocketcyber.com
        EU = https://api-eu.rocketcyber.com

    .EXAMPLE
        Add-RocketCyberBaseURI

        The base URI will use https://api-us.rocketcyber.com which is RocketCyber's default URI

    .EXAMPLE
        Add-RocketCyberBaseURI -DataCenter EU

        The base URI will use https://api-eu.rocketcyber.com which is RocketCyber's Europe URI

    .EXAMPLE
        'https://myapi.gateway.celerium.org' | Add-RocketCyberBaseURI

        The base URI is passed in from the pipeline and will use https://myapi.gateway.celerium.org

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Add-RocketCyberBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'CustomUri')]
    [Alias('Add-RCBaseUri', 'Set-RCBaseUri', 'Set-RocketCyberBaseURI')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true, Position = 0, ParameterSetName = 'CustomUri')]
        [ValidateNotNullOrEmpty()]
        [string]$BaseURI = 'https://api-us.rocketcyber.com',

        [Parameter(Mandatory = $true, ParameterSetName = 'DataCenter')]
        [ValidateSet('US', 'EU')]
        [string]$DataCenter
    )

    begin {}

    process {

        if ($PSCmdlet.ParameterSetName -eq 'DataCenter') {
            switch ($DataCenter) {
                'US' { $BaseURI = 'https://api-us.rocketcyber.com' }
                'EU' { $BaseURI = 'https://api-eu.rocketcyber.com' }
            }
        }

        $ParsedUri = $null
        if (-not [System.Uri]::TryCreate($BaseURI.Trim(), [System.UriKind]::Absolute, [ref]$ParsedUri) -or $ParsedUri.Scheme -ne 'https') {
            throw "The base URI [ $BaseURI ] is not valid, it must be an absolute https url such as https://api-us.rocketcyber.com"
        }

        $NormalizedUri = $ParsedUri.GetLeftPart([System.UriPartial]::Authority)

        Write-Verbose "Using URI: [ $NormalizedUri ]"
        Set-Variable -Name 'RocketCyberModuleBaseUri' -Value $NormalizedUri -Option ReadOnly -Scope Global -Force

    }

    end {}

}
