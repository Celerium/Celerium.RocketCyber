function Add-RocketCyberAPIKey {
<#
    .SYNOPSIS
        Sets the API key used to authenticate all API calls

    .DESCRIPTION
        The Add-RocketCyberAPIKey cmdlet sets the API key which is used to
        authenticate all API calls made to the RocketCyber API

        The API key is stored in memory as a SecureString

        RocketCyber API keys are created in the RocketCyber web interface
            Provider Settings > RocketCyber API

    .PARAMETER ApiKey
        Defines your API key as plain text

        If neither ApiKey nor ApiKeySecureString is defined the cmdlet will prompt
        you to enter the API key which will be stored as a SecureString

    .PARAMETER ApiKeySecureString
        Input a SecureString object containing the API key

    .EXAMPLE
        Add-RocketCyberAPIKey

        Prompts to enter in the API key which will be stored as a SecureString

    .EXAMPLE
        Add-RocketCyberAPIKey -ApiKey '12345'

        Converts the API key to a SecureString and stores it in a global variable

    .EXAMPLE
        '12345' | Add-RocketCyberAPIKey

        The API key is passed in from the pipeline

    .EXAMPLE
        Add-RocketCyberAPIKey -ApiKeySecureString (Read-Host -AsSecureString)

        Stores an existing SecureString object as the API key

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.RocketCyber/site/Internal/Add-RocketCyberAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'AsPlainText')]
    [Alias('Add-RCApiKey', 'Set-RCApiKey', 'Set-RocketCyberAPIKey')]
    Param (
        [Parameter(Mandatory = $false, Position = 0, ValueFromPipeline = $true, ParameterSetName = 'AsPlainText')]
        [AllowEmptyString()]
        [string]$ApiKey,

        [Parameter(Mandatory = $true, ParameterSetName = 'AsSecureString')]
        [ValidateNotNullOrEmpty()]
        [securestring]$ApiKeySecureString
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {

            'AsPlainText'       {
                if ($ApiKey) {
                    $SecureString = ConvertTo-SecureString $ApiKey -AsPlainText -Force
                }
                else {
                    $SecureString = Read-Host -Prompt 'Please enter your API key' -AsSecureString
                }
            }

            'AsSecureString'    { $SecureString = $ApiKeySecureString }

        }

        Set-Variable -Name 'RocketCyberModuleApiKey' -Value $SecureString -Option ReadOnly -Scope Global -Force

    }

    end {}

}
