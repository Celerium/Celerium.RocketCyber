function Get-RocketCyberEvent {
<#
    .SYNOPSIS
        Gets app event information from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberEvent cmdlet gets app event information for
        events associated to all or a defined account ID

        Use the Get-RocketCyberApp cmdlet to get app IDs

        Parameter set [ IndexByEvent ] - The Get-RocketCyberEvent cmdlet invokes the GET method of the /v3/events endpoint

        Parameter set [ IndexByEventSummary ] - The Get-RocketCyberEvent cmdlet invokes the GET method of the /v3/events/summary endpoint

    .PARAMETER AppId
        The app ID

    .PARAMETER Verdict
        The verdict of the event

        Multiple comma separated values can be inputted

        Allowed values:
            'informational', 'suspicious', 'malicious'

    .PARAMETER AccountId
        The account ID associated to the event

        If not provided, data will be pulled for all accounts
        accessible by the API key

        Multiple comma separated values can be inputted

    .PARAMETER UserId
        The RocketCyber user ID, when defined timezone conversions are performed

    .PARAMETER DeviceId
        The device ID associated to the event

    .PARAMETER EventSummary
        Shows a summary of events for each app

        AccountId cannot be an array when using this parameter

    .PARAMETER Details
        This parameter allows users to target specific attributes within the details object

        This requires you to define the attribute path (period separated) and the expected value

        The value can include wildcards (*)

        Example: (AppId 7)
            attributes.direction:outbound

    .PARAMETER Dates
        The date range for event detections

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Time | End Time

        Example:
            2022-05-09|2022-05-10
            2022-05-09|
                      |2022-05-10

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
            verdict:asc
            dates:desc

    .PARAMETER AllResults
        Returns all items from an endpoint by requesting every page of the results

    .EXAMPLE
        Get-RocketCyberEvent -AppId 7

        Gets the first 1000 AppId 7 events from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberEvent -AccountId 12345 -AppId 7

        Gets the first 1000 AppId 7 events from account 12345

    .EXAMPLE
        Get-RocketCyberEvent -AppId 7 -Sort dates:desc

        Gets the first 1000 AppId 7 events and the data set is sorted
        by dates in descending order

    .EXAMPLE
        Get-RocketCyberEvent -AppId 7 -Verdict suspicious -AllResults

        Gets every suspicious AppId 7 event

    .EXAMPLE
        Get-RocketCyberEvent -EventSummary -AccountId 12345

        Gets a summary of the events of each app from account 12345

    .NOTES
        Endpoint : GET /v3/events
        Endpoint : GET /v3/events/summary

        As of 2023-03
            Other than the parameters shown here, app specific parameters vary from app to app,
            however I have not found any documentation around this

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Events/Get-RocketCyberEvent.html
#>

    [CmdletBinding(DefaultParameterSetName = 'IndexByEvent')]
    [Alias('Get-RCEvent')]
    Param (
        [Parameter(Mandatory = $true, ParameterSetName = 'IndexByEvent')]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$AppId,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateSet('informational', 'suspicious', 'malicious')]
        [string[]]$Verdict,

        [Parameter(Mandatory = $false, ValueFromPipeline = $true, ParameterSetName = 'IndexByEvent')]
        [Parameter(Mandatory = $false, ValueFromPipeline = $true, ParameterSetName = 'IndexByEventSummary')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$AccountId,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$UserId,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateNotNullOrEmpty()]
        [string]$DeviceId,

        [Parameter(Mandatory = $true, ParameterSetName = 'IndexByEventSummary')]
        [switch]$EventSummary,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateNotNullOrEmpty()]
        [string]$Details,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateNotNullOrEmpty()]
        [string]$Dates,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [switch]$Config,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateRange(1, 1000)]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [ValidateNotNullOrEmpty()]
        [string[]]$Sort,

        [Parameter(Mandatory = $false, ParameterSetName = 'IndexByEvent')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'IndexByEventSummary'   { $ResourceUri = '/v3/events/summary' }
            default                 { $ResourceUri = '/v3/events' }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = $ResourceUri
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters -Exclude 'EventSummary'
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
