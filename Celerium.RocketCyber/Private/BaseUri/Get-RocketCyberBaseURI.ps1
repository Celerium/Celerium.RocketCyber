function Get-RocketCyberBaseURI {
<#
    .SYNOPSIS
        Shows the RocketCyber base URI

    .DESCRIPTION
        The Get-RocketCyberBaseURI cmdlet shows the RocketCyber base URI from
        the global variable

    .EXAMPLE
        Get-RocketCyberBaseURI

        Shows the RocketCyber base URI value defined in the global variable

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Get-RocketCyberBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-RCBaseUri')]
    Param ()

    begin {}

    process {

        if ([bool]$RocketCyberModuleBaseUri) { $RocketCyberModuleBaseUri }
        else { Write-Warning 'The RocketCyber base URI is not set. Run Add-RocketCyberBaseURI to set the base URI' }

    }

    end {}

}
