function Remove-RocketCyberAPIKey {
<#
    .SYNOPSIS
        Removes the RocketCyber API key from the global variable

    .DESCRIPTION
        The Remove-RocketCyberAPIKey cmdlet removes the RocketCyber API key
        from the global variable

    .EXAMPLE
        Remove-RocketCyberAPIKey

        Removes the RocketCyber API key from the global variable

    .EXAMPLE
        Remove-RocketCyberAPIKey -WhatIf

        Shows what would happen if the RocketCyber API key was removed

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Remove-RocketCyberAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Destroy', SupportsShouldProcess, ConfirmImpact = 'None')]
    [Alias('Remove-RCApiKey')]
    Param ()

    begin {}

    process {

        if ([bool]$RocketCyberModuleApiKey) {
            if ($PSCmdlet.ShouldProcess('RocketCyberModuleApiKey')) {
                Remove-Variable -Name 'RocketCyberModuleApiKey' -Scope Global -Force -ErrorAction SilentlyContinue
            }
        }
        else { Write-Warning 'The RocketCyber API key variable is not set. Nothing to remove' }

    }

    end {}

}
