function Remove-RocketCyberBaseURI {
<#
    .SYNOPSIS
        Removes the RocketCyber base URI global variable

    .DESCRIPTION
        The Remove-RocketCyberBaseURI cmdlet removes the RocketCyber base URI from
        the global variable

    .EXAMPLE
        Remove-RocketCyberBaseURI

        Removes the RocketCyber base URI value from the global variable

    .EXAMPLE
        Remove-RocketCyberBaseURI -WhatIf

        Shows what would happen if the RocketCyber base URI was removed

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Remove-RocketCyberBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Destroy', SupportsShouldProcess, ConfirmImpact = 'None')]
    [Alias('Remove-RCBaseUri')]
    Param ()

    begin {}

    process {

        if ([bool]$RocketCyberModuleBaseUri) {
            if ($PSCmdlet.ShouldProcess('RocketCyberModuleBaseUri')) {
                Remove-Variable -Name 'RocketCyberModuleBaseUri' -Scope Global -Force -ErrorAction SilentlyContinue
            }
        }
        else { Write-Warning 'The RocketCyber base URI variable is not set. Nothing to remove' }

    }

    end {}

}
