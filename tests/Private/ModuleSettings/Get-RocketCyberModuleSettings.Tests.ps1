<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Get-RocketCyberModuleSettings.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the Get-RocketCyberModuleSettings function

.DESCRIPTION
    Pester tests for the Get-RocketCyberModuleSettings function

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
        Add-RocketCyberBaseURI
        Add-RocketCyberAPIKey -ApiKey '12345'
    }

    Context "[ $CommandName ] testing function" {

        It "Has the Get-RCModuleSettings alias (1.x used the Export-RCModuleSettings alias by mistake)" {
            (Get-Alias -Name Get-RCModuleSettings).ResolvedCommandName | Should -Be 'Get-RocketCyberModuleSettings'
            (Get-Alias -Name Export-RCModuleSettings).ResolvedCommandName | Should -Be 'Export-RocketCyberModuleSettings'
        }

        It "Configuration file should contain the required values" {
            Export-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -WarningAction SilentlyContinue
            $Config = Get-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath
            $Config.RocketCyberModuleBaseUri | Should -Be 'https://api-us.rocketcyber.com'
            $Config.RocketCyberModuleApiKey | Should -Not -BeNullOrEmpty
        }

        It "Returns nothing when there is no configuration file" {
            Get-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath | Should -BeNullOrEmpty
        }

        It "Opens the configuration file with -OpenConfigFile & the 1.x -OpenConfFile alias" {
            Mock Invoke-Item -ModuleName $ModuleName {}
            Export-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -WarningAction SilentlyContinue
            Get-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -OpenConfigFile
            Get-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -OpenConfFile
            Should -Invoke Invoke-Item -ModuleName $ModuleName -Times 2 -Exactly
        }

    }

}
