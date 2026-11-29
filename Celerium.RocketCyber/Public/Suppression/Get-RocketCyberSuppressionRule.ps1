function Get-RocketCyberSuppressionRule {
<#
    .SYNOPSIS
        Gets suppression rules from the RocketCyber API

    .DESCRIPTION
        The Get-RocketCyberSuppressionRule cmdlet gets suppression rules
        from all or a defined account ID, or a single suppression rule by its ID

        Parameter set [ Index ] - The Get-RocketCyberSuppressionRule cmdlet invokes the GET method of the /v3/suppression/rules endpoint

        Parameter set [ ById ] - The Get-RocketCyberSuppressionRule cmdlet invokes the GET method of the /v3/suppression/rule/{ruleId} endpoint

    .PARAMETER ID
        The ID of a single suppression rule to return

    .PARAMETER AccountId
        The account ID associated to the suppression rule

        If not provided, data will be pulled for all accounts
        accessible by the API key

        Multiple comma separated values can be inputted

    .PARAMETER UserId
        The RocketCyber user ID, when defined timezone conversions are performed

        Required when a single suppression rule is requested with the ID parameter, the
        modifiedBy value of a suppression rule is a valid user ID

    .PARAMETER RuleId
        Filters the suppression rules by rule ID

        Multiple comma separated values can be inputted

    .PARAMETER RuleName
        Filters the suppression rules by rule name

        Multiple comma separated values can be inputted

    .PARAMETER Status
        The status of the suppression rules to request

        Allowed values:
            'active', 'expired'

    .PARAMETER StopDate
        This returns suppression rules that expire between the start and end date

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Date | End Date

        Example:
            2023-01-01|2023-02-01
            2023-01-01|
                      |2023-02-01

    .PARAMETER UpdatedAt
        This returns suppression rules that were modified between the start and end date

        Both the start and end dates are optional, but at least one is
        required to use this parameter

        Start Date | End Date

        Example:
            2023-01-01|2023-02-01
            2023-01-01|
                      |2023-02-01

    .PARAMETER ModifiedBy
        Filters the suppression rules by the ID of the user that last modified them

        Multiple comma separated values can be inputted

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
            ruleId:desc
            modifiedBy:asc

    .PARAMETER AllResults
        Returns all items from an endpoint by requesting every page of the results

    .EXAMPLE
        Get-RocketCyberSuppressionRule

        Gets the first 1000 suppression rules from all accounts accessible
        by the API key

    .EXAMPLE
        Get-RocketCyberSuppressionRule -AccountId 12345 -Status active -AllResults

        Gets every active suppression rule from account 12345

    .EXAMPLE
        Get-RocketCyberSuppressionRule -ID 100 -UserId 563

        Gets the suppression rule with the ID 100, the RocketCyber API requires a user ID for this request

    .NOTES
        Endpoint : GET /v3/suppression/rules
        Endpoint : GET /v3/suppression/rule/{ruleId}

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Suppression/Get-RocketCyberSuppressionRule.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCSuppressionRule')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$ID,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [Parameter(Mandatory = $false, ParameterSetName = 'ById')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$AccountId,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [Parameter(Mandatory = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$UserId,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$RuleId,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateNotNullOrEmpty()]
        [string[]]$RuleName,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateSet('active', 'expired')]
        [string]$Status,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateNotNullOrEmpty()]
        [string]$StopDate,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateNotNullOrEmpty()]
        [string]$UpdatedAt,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64[]]$ModifiedBy,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [switch]$Config,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateRange(1, 1000)]
        [int]$PageSize,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [ValidateNotNullOrEmpty()]
        [string[]]$Sort,

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [switch]$AllResults
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById'  { $ResourceUri = "/v3/suppression/rule/$ID" }
            default { $ResourceUri = '/v3/suppression/rules' }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = $ResourceUri
            UriFilter   = Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters -Exclude 'ID'
            AllResults  = $AllResults
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-RocketCyberRequest @InvokeParams

    }

    end {}

}
