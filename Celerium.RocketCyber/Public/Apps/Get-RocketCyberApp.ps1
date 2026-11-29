function Get-RocketCyberApp {
<#
    .SYNOPSIS
        Gets an accounts apps from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberApp cmdlet gets an accounts apps
        from the RocketCyber API

        Can be used with the Get-RocketCyberEvent cmdlet

        The Get-RocketCyberApp cmdlet invokes the GET method of the /v3/apps endpoint

    .PARAMETER AccountId
        The account ID to pull data for

        If not provided, data will be pulled for all accounts
        accessible by the API key

    .PARAMETER Status
        The type of apps to request

        Allowed values:
            'active', 'inactive'

        Default value: 'active'

    .PARAMETER Sort
        The apps will be sorted based on this property

        Allowed values:
            'id', 'name'

        Default value: 'id'

    .PARAMETER Order
        The order of the sort, used with the Sort parameter

        Allowed values:
            'asc', 'desc'

        Default value: 'asc'

    .EXAMPLE
        Get-RocketCyberApp

        Gets active apps from accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberApp -AccountId 12345

        Gets active apps from account 12345

    .EXAMPLE
        Get-RocketCyberApp -AccountId 12345 -Status inactive -Sort name -Order desc

        Gets inactive apps from account 12345 sorted by name in descending order

    .NOTES
        Endpoint : GET /v3/apps

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Apps/Get-RocketCyberApp.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCApp')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$AccountId,

        [Parameter(Mandatory = $false)]
        [ValidateSet('active', 'inactive')]
        [string]$Status,

        [Parameter(Mandatory = $false)]
        [ValidateSet('id', 'name')]
        [string]$Sort,

        [Parameter(Mandatory = $false)]
        [ValidateSet('asc', 'desc')]
        [string]$Order
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = '/v3/apps'
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
