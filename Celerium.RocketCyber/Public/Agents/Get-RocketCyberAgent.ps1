function Get-RocketCyberAgent {
<#
    .SYNOPSIS
        Gets RocketCyber agents from an account

    .DESCRIPTION
        The Get-RocketCyberAgent cmdlet gets all the device information
        for all devices associated to the account ID provided

        The Get-RocketCyberAgent cmdlet invokes the GET method of the /v3/agents endpoint

    .PARAMETER AccountId
        The account ID associated to the device

        If not provided, data will be pulled for all accounts
        accessible by the API key

        Multiple comma separated values can be inputted

    .PARAMETER ID
        The agent ID

        Multiple comma separated values can be inputted

    .PARAMETER Hostname
        The device hostname

        Multiple comma separated values can be inputted

    .PARAMETER IP
        The IP address tied to the device

        Multiple comma separated values can be inputted

    .PARAMETER Created
        The date range for when agents were created

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Cannot be used with the StartDate & EndDate parameters

        Start UTC Time | End UTC Time

        Example:
            2022-05-09T00:33:38.245Z|2022-05-10T23:59:38.245Z
            2022-05-09T00:33:38.245Z|
                                    |2022-05-10T23:59:38.245Z

    .PARAMETER StartDate
        The friendly start date for when agents were created

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Cannot be used with the Created parameter

        Date needs to be inputted as yyyy-mm-dd hh:mm:ss

    .PARAMETER EndDate
        The friendly end date for when agents were created

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Cannot be used with the Created parameter

        Date needs to be inputted as yyyy-mm-dd hh:mm:ss

    .PARAMETER OS
        The OS used by the device

        As of 2023-03 using * does not appear to work correctly

        Example:
            Windows*
            Windows

    .PARAMETER Version
        The agent version

        As of 2023-03 this filter appears not to work correctly

        Example:
            Server 2019

    .PARAMETER Connectivity
        The connectivity status of the agent

        Multiple comma separated values can be inputted

        Allowed values:
            'online', 'offline', 'isolated'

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
            hostname:asc
            accountId:desc

    .PARAMETER AllResults
        Returns all items from an endpoint by requesting every page of the results

    .EXAMPLE
        Get-RocketCyberAgent

        Gets the first 1000 agents from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberAgent -AccountId 12345

        Gets the first 1000 agents from account 12345

    .EXAMPLE
        Get-RocketCyberAgent -ID 'e9487ac5443c1b514f8f2c7ca256bb46'

        Gets the agent with the defined ID

    .EXAMPLE
        Get-RocketCyberAgent -AccountId 12345 -Sort hostname:asc

        Gets the first 1000 agents from account 12345

        Data is sorted by hostname and returned in ascending order

    .EXAMPLE
        Get-RocketCyberAgent -AccountId 12345 -Connectivity offline,isolated -AllResults

        Gets every agent from account 12345 that is either offline or isolated

    .NOTES
        Endpoint : GET /v3/agents

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Agents/Get-RocketCyberAgent.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCAgent')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$AccountId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$ID,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$Hostname,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$IP,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateNotNullOrEmpty()]
        [string]$Created,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByCustomTime')]
        [ValidateNotNullOrEmpty()]
        [datetime]$StartDate,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByCustomTime')]
        [ValidateNotNullOrEmpty()]
        [datetime]$EndDate,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$OS,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Version,

        [Parameter(Mandatory = $false)]
        [ValidateSet('online', 'offline', 'isolated')]
        [string[]]$Connectivity,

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

        $UriParameters = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters -Exclude 'StartDate', 'EndDate'

        if ($PSCmdlet.ParameterSetName -eq 'IndexByCustomTime') {

            $StartTime  = if ($PSBoundParameters.ContainsKey('StartDate')) { $StartDate.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ', [System.Globalization.CultureInfo]::InvariantCulture) } else { '' }
            $EndTime    = if ($PSBoundParameters.ContainsKey('EndDate'))   { $EndDate.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ', [System.Globalization.CultureInfo]::InvariantCulture) } else { '' }

            Write-Verbose "Converting [ $StartDate | $EndDate ] to [ $StartTime|$EndTime ]"
            $UriParameters['created'] = $StartTime + '|' + $EndTime

        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = '/v3/agents'
            UriFilter   = $UriParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
