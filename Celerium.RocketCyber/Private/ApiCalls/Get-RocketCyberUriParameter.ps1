function Get-RocketCyberUriParameter {
<#
    .SYNOPSIS
        Gets the query string parameters from a public function

    .DESCRIPTION
        The Get-RocketCyberUriParameter cmdlet filters the bound parameters of a public
        function down to only the ones that are sent as query string parameters

        PowerShell common parameters, module parameters (AllResults), and any parameter
        used elsewhere in the request (such as path parameters) are removed

        This is an internal helper function that is used by all public functions

    .PARAMETER BoundParameter
        The $PSBoundParameters hashtable of the calling function

    .PARAMETER Exclude
        Names of parameters that are not query string parameters

    .PARAMETER NameMap
        Hashtable that maps a PowerShell parameter name to the API parameter name

        Parameters without a mapping are sent using their PascalCase name with the first letter
        lowercased (AccountId = accountId). Names that are all uppercase are lowercased (ID = id)

    .EXAMPLE
        Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters -Exclude 'RuleId'

        Returns a hashtable of all bound parameters except common parameters & RuleId

    .EXAMPLE
        Get-RocketCyberUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'MACAddress' = 'macAddress' }

        Returns a hashtable of all bound parameters & sends the MACAddress parameter as macAddress

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Get-RocketCyberUriParameter.html
#>

    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$BoundParameter,

        [Parameter(Mandatory = $false)]
        [string[]]$Exclude = @(),

        [Parameter(Mandatory = $false)]
        [hashtable]$NameMap = @{}
    )

    begin {

        $ExcludedParameters = @(
            'Debug', 'ErrorAction', 'ErrorVariable', 'InformationAction', 'InformationVariable', 'OutBuffer', 'OutVariable',
            'PipelineVariable', 'ProgressAction', 'Verbose', 'WarningAction', 'WarningVariable', 'WhatIf', 'Confirm',
            'AllResults'
        ) + $Exclude

    }

    process {

        $UriFilter = @{}

        foreach ($Key in $BoundParameter.Keys) {

            if ($ExcludedParameters -contains $Key) { continue }

            $ApiName =  if ($NameMap.ContainsKey($Key))     { $NameMap[$Key] }
                        elseif ($Key -cmatch '^[A-Z]+$')    { $Key.ToLowerInvariant() }
                        else                                { $Key.Substring(0,1).ToLowerInvariant() + $Key.Substring(1) }

            $UriFilter[$ApiName] = $BoundParameter[$Key]

        }

        return $UriFilter

    }

    end {}

}
