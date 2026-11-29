<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Import-RocketCyberModuleSettings.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the Import-RocketCyberModuleSettings function

.DESCRIPTION
    Pester tests for the Import-RocketCyberModuleSettings function

    Invoke-WebRequest & Invoke-RestMethod are mocked to throw, so no real API calls are ever made

.PARAMETER ModuleName
    The name of the local module to import

    Default value: Celerium.RocketCyber

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.EXAMPLE
    .\build\Invoke-PesterTests.ps1 -Version 2.0.0

.LINK
    https://celerium.org

#>

#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.0.0' }

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$ModuleName = 'Celerium.RocketCyber',

    [Parameter(Mandatory=$true)]
    [ValidateNotNullOrEmpty()]
    [string]$Version,

    [Parameter(Mandatory=$true)]
    [ValidateSet('built','notBuilt')]
    [string]$BuildTarget
)

BeforeDiscovery {
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    $CommandName    = $PesterTestName -replace '.Tests.ps1',''
}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
    Add-FakeHttpException

    # Safety net so that a test without its own mock can never make a real request
    Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    Mock Start-Sleep -ModuleName $ModuleName {}

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing [ $CommandName ] function with [ $PesterTestName ]" -Tag @('moduleSettings') {
    BeforeEach {
        $ExportPath = Join-Path -Path $TestDrive -ChildPath "Celerium.RocketCyber.Tests.$([guid]::NewGuid().ToString('N'))"
    }

    Context "[ $CommandName ] testing function" {

        It "No configuration should populate the baseline variables" {
            Remove-RocketCyberBaseURI -WarningAction SilentlyContinue
            Import-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -RocketCyberConfigFile 'invalid.psd1'

            Get-RocketCyberBaseURI | Should -Be 'https://api-us.rocketcyber.com'
            $RocketCyberModuleUserAgent | Should -Match '^Celerium.RocketCyber/'
        }

        It "Saved configuration session should contain the required variables" {
            Add-RocketCyberBaseURI -DataCenter EU
            Add-RocketCyberAPIKey -ApiKey '12345'
            Export-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -WarningAction SilentlyContinue

            Remove-RocketCyberAPIKey
            Remove-RocketCyberBaseURI
            Import-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath

            Get-RocketCyberBaseURI | Should -Be 'https://api-eu.rocketcyber.com'
            Get-RocketCyberAPIKey -AsPlainText | Should -Be '12345'
        }

        It "Normalizes a saved 1.x base URI that includes the /v3 API path" {
            New-Item -Path $ExportPath -ItemType Directory > $null
            Set-Content -Path (Join-Path -Path $ExportPath -ChildPath 'config.psd1') -Value "@{ RocketCyberModuleBaseUri = 'https://api-eu.rocketcyber.com/v3' }"

            Import-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath
            Get-RocketCyberBaseURI | Should -Be 'https://api-eu.rocketcyber.com'
        }

        It "Saved configuration session should NOT contain temp variables" {
            Add-RocketCyberBaseURI
            Add-RocketCyberAPIKey -ApiKey '12345'
            Export-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -WarningAction SilentlyContinue
            Import-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath

            Get-Variable -Name TempConfig -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Environment variables take precedence over the configuration file" {
            Add-RocketCyberBaseURI
            Add-RocketCyberAPIKey -ApiKey '12345'
            Export-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -WarningAction SilentlyContinue

            try {
                $env:ROCKETCYBER_BASE_URI = 'https://api-eu.rocketcyber.com'
                $env:ROCKETCYBER_API_KEY  = 'from-environment'
                Import-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath
            }
            finally {
                Remove-Item -Path Env:\ROCKETCYBER_BASE_URI, Env:\ROCKETCYBER_API_KEY -ErrorAction SilentlyContinue
            }

            Get-RocketCyberBaseURI | Should -Be 'https://api-eu.rocketcyber.com'
            Get-RocketCyberAPIKey -AsPlainText | Should -Be 'from-environment'
        }

        It "An invalid base URI environment variable only writes a warning" {
            try {
                $env:ROCKETCYBER_BASE_URI = 'http://not-https.example.org'
                Import-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -WarningAction SilentlyContinue -WarningVariable ImportWarning
            }
            finally {
                Remove-Item -Path Env:\ROCKETCYBER_BASE_URI -ErrorAction SilentlyContinue
            }

            [bool]$ImportWarning | Should -BeTrue
            Get-RocketCyberBaseURI | Should -Be 'https://api-us.rocketcyber.com'
        }

    }

}
