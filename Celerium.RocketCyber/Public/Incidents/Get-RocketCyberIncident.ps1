function Get-RocketCyberIncident {
<#
    .SYNOPSIS
        Gets incident information from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberIncident cmdlet gets incident information
        associated to all or a defined account ID

        The Get-RocketCyberIncident cmdlet invokes the GET method of the /v3/incidents endpoint

    .PARAMETER ID
        The RocketCyber incident ID

        Multiple comma separated values can be inputted

    .PARAMETER Title
        The title of the incident

        Example:
            Office

        Multiple comma separated values can be inputted

    .PARAMETER AccountId
        The account ID associated to the incident

        If not provided, data will be pulled for all accounts
        accessible by the API key

        Multiple comma separated values can be inputted

    .PARAMETER Description
        The description of the incident

        Example:
            administrative

        Multiple comma separated values can be inputted

    .PARAMETER Remediation
        The remediation for the incident

        Example:
            permission

        As of 2023-03 this parameter does not appear to work

    .PARAMETER ResolvedAt
        This returns incidents resolved between the start and end date

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Time | End Time

        Example:
            2022-05-09|2022-05-10
            2022-05-09|
                      |2022-05-10

    .PARAMETER CreatedAt
        This returns incidents created between the start and end date

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Time | End Time

        Example:
            2022-05-09|2022-05-10
            2022-05-09|
                      |2022-05-10

    .PARAMETER PublishedAt
        This returns incidents published between the start and end date

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Time | End Time

        Example:
            2022-05-09|2022-05-10
            2022-05-09|
                      |2022-05-10

    .PARAMETER Status
        The type of incidents to request

        Multiple comma separated values can be inputted

        Allowed values:
            'open', 'resolved', 'suppressed'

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
            title:desc

    .PARAMETER Order
        The order of the sort when the Sort parameter does not define one

        Allowed values:
            'asc', 'desc'

    .PARAMETER AllResults
        Returns all items from an endpoint by requesting every page of the results

    .EXAMPLE
        Get-RocketCyberIncident

        Gets the first 1000 incidents from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberIncident -AccountId 12345 -ID 9876

        Gets the defined incident ID from the defined AccountId

    .EXAMPLE
        Get-RocketCyberIncident -Title nmap -ResolvedAt '2023-01-01|'

        Gets the first 1000 incidents from all accounts accessible
        by the API key that were resolved after the defined
        start date with the defined word in the title

    .EXAMPLE
        Get-RocketCyberIncident -Description audit -CreatedAt '|2023-03-01'

        Gets the first 1000 incidents from all accounts accessible
        by the API key that were created before the defined
        end date with the defined word in the description

    .EXAMPLE
        Get-RocketCyberIncident -Status resolved -Sort title:asc -AllResults

        Gets every resolved incident from all accounts accessible
        by the API key and the data is returned by title in
        ascending order

    .NOTES
        Endpoint : GET /v3/incidents

        As of 2023-03:
            Using wildcards in the query string does not work as the endpoint
            already searches via wildcard. If you use a wildcard '*' it
            will not return any results

        The remediation parameter does not appear to work

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Incidents/Get-RocketCyberIncident.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCIncident')]
    Param (
        [Parameter(Mandatory = $false)]
        [ValidateRange(1, [int]::MaxValue)]
        [int[]]$ID,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$Title,

        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$AccountId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$Description,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Remediation,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$ResolvedAt,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$CreatedAt,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$PublishedAt,

        [Parameter(Mandatory = $false)]
        [ValidateSet('open', 'resolved', 'suppressed')]
        [string[]]$Status,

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
        [ValidateSet('asc', 'desc')]
        [string]$Order,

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
            ResourceURI = '/v3/incidents'
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
