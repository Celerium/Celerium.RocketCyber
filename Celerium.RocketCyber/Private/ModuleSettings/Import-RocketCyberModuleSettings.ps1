function Import-RocketCyberModuleSettings {
<#
    .SYNOPSIS
        Imports the RocketCyber BaseURI & API key information to the current session

    .DESCRIPTION
        The Import-RocketCyberModuleSettings cmdlet imports the RocketCyber BaseURI & API key
        information stored in the RocketCyber configuration file to the users current session

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.RocketCyber

        When no configuration file exists the default base URI (https://api-us.rocketcyber.com) is used

        The ROCKETCYBER_BASE_URI & ROCKETCYBER_API_KEY environment variables are also supported
        and take precedence over the values stored in the configuration file

    .PARAMETER RocketCyberConfigPath
        Define the location to store the RocketCyber configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.RocketCyber

    .PARAMETER RocketCyberConfigFile
        Define the name of the RocketCyber configuration file

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Import-RocketCyberModuleSettings

        Validates that the configuration file created with the Export-RocketCyberModuleSettings cmdlet exists
        then imports the stored data into the current users session

        The default location of the RocketCyber configuration file is:
            $env:USERPROFILE\Celerium.RocketCyber\config.psd1

    .EXAMPLE
        Import-RocketCyberModuleSettings -RocketCyberConfigPath C:\Celerium.RocketCyber -RocketCyberConfigFile MyConfig.psd1

        Validates that the configuration file created with the Export-RocketCyberModuleSettings cmdlet exists
        then imports the stored data into the current users session

        The location of the RocketCyber configuration file in this example is:
            C:\Celerium.RocketCyber\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Import-RocketCyberModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Set')]
    [Alias('Import-RCModuleSettings')]
    Param (
        [Parameter()]
        [Alias('RocketCyberConfPath')]
        [string]$RocketCyberConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.RocketCyber"}else{".Celerium.RocketCyber"}) ),

        [Parameter()]
        [Alias('RocketCyberConfFile')]
        [string]$RocketCyberConfigFile = 'config.psd1'
    )

    begin {

        $RocketCyberConfig = Join-Path -Path $RocketCyberConfigPath -ChildPath $RocketCyberConfigFile

        $ModuleVersion = if ($MyInvocation.MyCommand.Version) { $MyInvocation.MyCommand.Version.ToString() } else { '2.0.0' }

        switch ($PSVersionTable.PSEdition){
            'Core'      { $UserAgent = "Celerium.RocketCyber/$ModuleVersion - PowerShell/$($PSVersionTable.PSVersion) ($($PSVersionTable.Platform) $($PSVersionTable.OS))" }
            'Desktop'   { $UserAgent = "Celerium.RocketCyber/$ModuleVersion - WindowsPowerShell/$($PSVersionTable.PSVersion) ($($PSVersionTable.BuildVersion))" }
            default     { $UserAgent = "Celerium.RocketCyber/$ModuleVersion - PowerShell/$($PSVersionTable.PSVersion)" }
        }

    }

    process {

        Set-Variable -Name 'RocketCyberModuleUserAgent' -Value $UserAgent -Scope Global -Force

        if (Test-Path -Path $RocketCyberConfig) {

            try {
                $TempConfig = Import-PowerShellDataFile -Path $RocketCyberConfig -ErrorAction Stop

                # Sent to the function to normalize the base URI, such as an older https://api-us.rocketcyber.com/v3 value
                if ($TempConfig.RocketCyberModuleBaseUri) { Add-RocketCyberBaseURI -BaseURI $TempConfig.RocketCyberModuleBaseUri }
                else { Add-RocketCyberBaseURI }

                if ($TempConfig.RocketCyberModuleApiKey) {
                    $ApiKey = ConvertTo-SecureString $TempConfig.RocketCyberModuleApiKey
                    Set-Variable -Name 'RocketCyberModuleApiKey' -Value $ApiKey -Option ReadOnly -Scope Global -Force
                }

                Write-Verbose "The Celerium.RocketCyber Module configuration loaded successfully from [ $RocketCyberConfig ]"
            }
            catch {
                Write-Warning "The Celerium.RocketCyber Module configuration at [ $RocketCyberConfig ] could not be loaded - $($_.Exception.Message)"
            }
            finally {
                Remove-Variable -Name 'TempConfig' -ErrorAction SilentlyContinue
            }

        }
        else {
            Write-Verbose "No configuration file found at [ $RocketCyberConfig ] run Add-RocketCyberAPIKey & Add-RocketCyberBaseURI to get started"

            Add-RocketCyberBaseURI
        }

        # Environment variables take precedence & are the recommended method for CI\CD, Linux, & macOS
        if ($env:ROCKETCYBER_BASE_URI) {
            try { Add-RocketCyberBaseURI -BaseURI $env:ROCKETCYBER_BASE_URI }
            catch { Write-Warning "The ROCKETCYBER_BASE_URI environment variable is not valid - $($_.Exception.Message)" }
        }

        if ($env:ROCKETCYBER_API_KEY) {
            Add-RocketCyberAPIKey -ApiKey $env:ROCKETCYBER_API_KEY
        }

    }

    end {}

}
