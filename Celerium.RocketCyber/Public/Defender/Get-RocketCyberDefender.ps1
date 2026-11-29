function Get-RocketCyberDefender {
<#
    .SYNOPSIS
        Gets defender information from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberDefender cmdlet gets an accounts defender information
        from the RocketCyber API

        This includes various health & risk values

        The Get-RocketCyberDefender cmdlet invokes the GET method of the /v3/defender endpoint

    .PARAMETER AccountId
        The account ID to pull data for

        If not provided, data will be pulled for all accounts
        accessible by the API key

    .EXAMPLE
        Get-RocketCyberDefender

        Gets defender information from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberDefender -AccountId 12345

        Gets defender information from account 12345

    .NOTES
        Endpoint : GET /v3/defender

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Defender/Get-RocketCyberDefender.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCDefender')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$AccountId
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = '/v3/defender'
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
