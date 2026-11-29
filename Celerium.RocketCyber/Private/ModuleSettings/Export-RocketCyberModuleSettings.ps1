function Export-RocketCyberModuleSettings {
<#
    .SYNOPSIS
        Exports the RocketCyber BaseURI & API key information to file

    .DESCRIPTION
        The Export-RocketCyberModuleSettings cmdlet exports the RocketCyber BaseURI & API key information to file

        Making use of PowerShell's System.Security.SecureString type, exporting module settings encrypts your API key in a format
        that can only be unencrypted with the your Windows account as this encryption is tied to your user principal
        This means that you cannot copy your configuration file to another computer or user account and expect it to work

        On Linux & macOS the SecureString is NOT encrypted, it is recommended to use the ROCKETCYBER_BASE_URI
        & ROCKETCYBER_API_KEY environment variables or a secret store instead

    .PARAMETER RocketCyberConfigPath
        Define the location to store the RocketCyber configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.RocketCyber

    .PARAMETER RocketCyberConfigFile
        Define the name of the RocketCyber configuration file

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Export-RocketCyberModuleSettings

        Validates that the BaseURI & API key are set then exports their values
        to the current user's RocketCyber configuration file located at:
            $env:USERPROFILE\Celerium.RocketCyber\config.psd1

    .EXAMPLE
        Export-RocketCyberModuleSettings -RocketCyberConfigPath C:\Celerium.RocketCyber -RocketCyberConfigFile MyConfig.psd1

        Validates that the BaseURI & API key are set then exports their values
        to the current user's RocketCyber configuration file located at:
            C:\Celerium.RocketCyber\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Export-RocketCyberModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Set')]
    [Alias('Export-RCModuleSettings')]
    Param (
        [Parameter()]
        [Alias('RocketCyberConfPath')]
        [string]$RocketCyberConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.RocketCyber"}else{".Celerium.RocketCyber"}) ),

        [Parameter()]
        [Alias('RocketCyberConfFile')]
        [string]$RocketCyberConfigFile = 'config.psd1'
    )

    begin {}

    process {

        if ($IsWindows -or $PSEdition -eq 'Desktop') {
            Write-Verbose "Secrets are stored using the Windows Data Protection API (DPAPI)"
        }
        else {
            Write-Warning "DPAPI provides user context encryption in Windows but NOT in other operating systems like Linux or UNIX. It is recommended to use the ROCKETCYBER_BASE_URI & ROCKETCYBER_API_KEY environment variables or a more secure & cross-platform storage method"
        }

        $RocketCyberConfig = Join-Path -Path $RocketCyberConfigPath -ChildPath $RocketCyberConfigFile

        $GlobalModuleVariables = @('RocketCyberModuleBaseUri', 'RocketCyberModuleApiKey')

        $MissingVariables = foreach ($GlobalVariable in $GlobalModuleVariables) {
            if (-not (Get-Variable -Name $GlobalVariable -ErrorAction SilentlyContinue)) { $GlobalVariable }
        }

        if ($MissingVariables) {
            throw "Failed to export RocketCyber Module settings, the required module variables [ $($MissingVariables -join ', ') ] are not set"
        }

        $SecureString = $RocketCyberModuleApiKey | ConvertFrom-SecureString

        if ($IsWindows -or $PSEdition -eq 'Desktop') {
            New-Item -Path $RocketCyberConfigPath -ItemType Directory -Force | ForEach-Object { $_.Attributes = $_.Attributes -bor "Hidden" }
        }
        else {
            New-Item -Path $RocketCyberConfigPath -ItemType Directory -Force > $null
        }

@"
@{
    RocketCyberModuleBaseUri    = '$($RocketCyberModuleBaseUri -replace "'","''")'
    RocketCyberModuleApiKey     = '$SecureString'
}
"@ | Out-File -FilePath $RocketCyberConfig -Force

    }

    end {}

}
