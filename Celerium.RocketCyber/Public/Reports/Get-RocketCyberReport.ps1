function Get-RocketCyberReport {
<#
    .SYNOPSIS
        Gets a report export from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberReport cmdlet gets a CSV or JSON report export of
        incidents, agents, firewalls, events, or suppression rules from the RocketCyber API

        The report is created for a RocketCyber user, so the user ID is required

        The RocketCyber API documentation sends a source-key header (console report key) with
        this request, use the SourceKey parameter when your RocketCyber account requires it

        The Get-RocketCyberReport cmdlet invokes the GET method of the /v3/reportApi endpoint

    .PARAMETER UserId
        The ID of the RocketCyber user the report is created for

    .PARAMETER FileType
        The file type of the report

        Allowed values:
            'csv', 'json'

    .PARAMETER ItemType
        The type of items to include in the report

        Allowed values:
            'incidents', 'agents', 'firewalls', 'events', 'suppressionRules'

    .PARAMETER AccountId
        The account ID to pull data for

        If not provided, data will be pulled for all accounts
        accessible by the API key

        Multiple comma separated values can be inputted

    .PARAMETER AppId
        The app ID, used with the events item type

        Use the Get-RocketCyberApp cmdlet to get app IDs

    .PARAMETER ID
        Filters the report by item ID

        Multiple comma separated values can be inputted

    .PARAMETER Title
        Filters the report by title, used with the incidents item type

        Example:
            *Office*

    .PARAMETER Description
        Filters the report by description, used with the incidents item type

        Example:
            *administrative*

    .PARAMETER Remediation
        Filters the report by remediation, used with the incidents item type

        Example:
            *permission

    .PARAMETER CreatedAt
        This returns items created between the start and end date

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Date | End Date

        Example:
            2022-05-09|2022-05-10
            2022-05-09|
                      |2022-05-10

    .PARAMETER Dates
        The date range for event detections, used with the events item type

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Date | End Date

        Example:
            2022-04-12|2022-05-11

    .PARAMETER RuleName
        Filters the report by rule name, used with the suppressionRules item type

    .PARAMETER IPAddress
        Filters the report by IP address

        Example:
            64*

    .PARAMETER DeviceId
        Filters the report by device ID

    .PARAMETER EventId
        Filters the report by event ID, used with the events item type

        Example:
            4625

    .PARAMETER CreatorId
        Filters the report by the ID of the user that created the item

    .PARAMETER SourceKey
        The console report key that is sent as the source-key header

        The RocketCyber API documentation sends this header with this request, the request
        is rejected (401) by some accounts without it

    .EXAMPLE
        Get-RocketCyberReport -UserId 12345 -FileType json -ItemType suppressionRules

        Gets a JSON report of the suppression rules of all accounts accessible by the API key

    .EXAMPLE
        Get-RocketCyberReport -UserId 12345 -FileType csv -ItemType events -AccountId 2 -AppId 5 -Dates '2022-04-12|2022-05-11'

        Gets a CSV report of the AppId 5 events of account 2 in the defined date range

    .EXAMPLE
        Get-RocketCyberReport -UserId 12345 -FileType csv -ItemType incidents -Title '*Office*' | Set-Content -Path .\Incidents.csv

        Saves a CSV report of the incidents with Office in the title

    .NOTES
        Endpoint : GET /v3/reportApi

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Reports/Get-RocketCyberReport.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCReport')]
    Param (
        [Parameter(Mandatory = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$UserId,

        [Parameter(Mandatory = $true)]
        [ValidateSet('csv', 'json')]
        [string]$FileType,

        [Parameter(Mandatory = $true)]
        [ValidateSet('incidents', 'agents', 'firewalls', 'events', 'suppressionRules')]
        [string]$ItemType,

        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$AccountId,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$AppId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$ID,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Title,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Description,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Remediation,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$CreatedAt,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Dates,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$RuleName,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$IPAddress,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$DeviceId,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$EventId,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$CreatorId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$SourceKey
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = '/v3/reportApi'
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters -Exclude 'SourceKey' -NameMap @{ 'IPAddress' = 'ipAddress' }
        }

        # The debug variable never contains the source key
        $DebugParams = @{} + $InvokeParams
        if ($SourceKey) {
            $InvokeParams['Headers'] = @{ 'source-key' = $SourceKey }
            $DebugParams['Headers'] = @{ 'source-key' = '*******' }
        }

        Set-Variable -Name $ParameterName -Value $DebugParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
