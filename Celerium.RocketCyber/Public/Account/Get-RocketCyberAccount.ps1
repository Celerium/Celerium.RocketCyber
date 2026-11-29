function Get-RocketCyberAccount {
<#
    .SYNOPSIS
        Gets account information from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberAccount cmdlet gets account information for all
        accounts or for a given account ID from the RocketCyber API

        The Get-RocketCyberAccount cmdlet invokes the GET method of the /v3/account endpoint

    .PARAMETER AccountId
        The account ID to pull data for

        If not provided, data will be pulled for all accounts
        accessible by the API key

    .PARAMETER Details
        Should additional details for each sub-account be displayed
        in the return data

    .EXAMPLE
        Get-RocketCyberAccount

        Account data will be retrieved from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberAccount -AccountId 12345

        Account data will be retrieved for the account with the AccountId 12345

    .EXAMPLE
        12345 | Get-RocketCyberAccount -Details

        Account data, including the details of each sub-account, will be retrieved
        for the account with the AccountId 12345

    .NOTES
        Endpoint : GET /v3/account

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Account/Get-RocketCyberAccount.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCAccount')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$AccountId,

        [Parameter(Mandatory = $false)]
        [switch]$Details
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = '/v3/account'
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
