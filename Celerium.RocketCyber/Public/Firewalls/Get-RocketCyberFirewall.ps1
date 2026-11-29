function Get-RocketCyberFirewall {
<#
    .SYNOPSIS
        Gets RocketCyber firewalls from an account

    .DESCRIPTION
        The Get-RocketCyberFirewall cmdlet gets firewalls from
        all or a defined account ID

        The Get-RocketCyberFirewall cmdlet invokes the GET method of the /v3/firewalls endpoint

    .PARAMETER AccountId
        The account ID associated to the device

        If not provided, data will be pulled for all accounts
        accessible by the API key

        Multiple comma separated values can be inputted

    .PARAMETER DeviceId
        The device ID tied to the device

    .PARAMETER IPAddress
        The IP address tied to the device

        As of 2023-03 this endpoint does not return
        IP address information

        Example:
            172.25.5.254

    .PARAMETER MACAddress
        The MAC address tied to the device

        Example:
            ae:b1:69:29:55:24

        Multiple comma separated values can be inputted

    .PARAMETER Type
        The type of device

        Example:
            SonicWall,Fortinet

        Multiple comma separated values can be inputted

    .PARAMETER Counters
        Flag to include additional firewall counter data

    .PARAMETER Config
        Includes the config object in the response

    .PARAMETER Page
        The target page of data

        This is used with the PageSize parameter to determine how many
        and which items to return

        Default value: 1

    .PARAMETER PageSize
        The number of items to return from the data set

        Default value: 1000

    .PARAMETER Sort
        The sort order for the items queried

        Not all values can be sorted

        Multiple comma separated values can be inputted

        Example:
            accountId:asc
            accountId:desc

    .PARAMETER AllResults
        Returns all items from an endpoint by requesting every page of the results

    .EXAMPLE
        Get-RocketCyberFirewall

        Gets the first 1000 firewalls from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberFirewall -AccountId 12345

        The first 1000 firewalls are pulled from AccountId 12345

    .EXAMPLE
        Get-RocketCyberFirewall -MACAddress '11:22:33:aa:bb:cc'

        Get the firewall with the defined MACAddress

    .EXAMPLE
        Get-RocketCyberFirewall -Type SonicWall,Fortinet -AllResults

        Get every firewall with the defined type

    .NOTES
        Endpoint : GET /v3/firewalls

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Firewalls/Get-RocketCyberFirewall.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCFirewall')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$AccountId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$DeviceId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$IPAddress,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$MACAddress,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$Type,

        [Parameter(Mandatory = $false)]
        [switch]$Counters,

        [Parameter(Mandatory = $false)]
        [switch]$Config,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Page,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 1000)]
        [int]$PageSize,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$Sort,

        [Parameter(Mandatory = $false)]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = '/v3/firewalls'
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'IPAddress' = 'ipAddress'; 'MACAddress' = 'macAddress' }
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
