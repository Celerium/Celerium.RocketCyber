<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Export-RocketCyberModuleSettings.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the Export-RocketCyberModuleSettings function

.DESCRIPTION
    Pester tests for the Export-RocketCyberModuleSettings function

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

        It "Should export successfully" {
            Export-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -WarningAction SilentlyContinue
            Join-Path -Path $ExportPath -ChildPath 'config.psd1' | Should -Exist
        }

        It "Configuration directory should be hidden" -Skip:(-not ($PSEdition -eq 'Desktop' -or $IsWindows)) {
            Export-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -WarningAction SilentlyContinue
            (Get-Item -Path $ExportPath -Force).Attributes -band [System.IO.FileAttributes]::Hidden | Should -Be ([System.IO.FileAttributes]::Hidden)
        }

        It "Configuration file should contain the base URI & an encrypted API key" {
            Export-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -RocketCyberConfigFile 'MyConfig.psd1' -WarningAction SilentlyContinue
            $Config = Import-PowerShellDataFile -Path (Join-Path -Path $ExportPath -ChildPath 'MyConfig.psd1')
            $Config.RocketCyberModuleBaseUri | Should -Be 'https://api-us.rocketcyber.com'
            $Config.RocketCyberModuleApiKey | Should -Not -BeNullOrEmpty
            $Config.RocketCyberModuleApiKey | Should -Not -Be '12345'
        }

        It "Throws (and does not exit the session) when the API key is not set" {
            Remove-RocketCyberAPIKey
            { Export-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -WarningAction SilentlyContinue } | Should -Throw '*RocketCyberModuleApiKey*'
            $ExportPath | Should -Not -Exist
        }

        It "Keeps the 1.x parameter names as aliases" {
            Export-RocketCyberModuleSettings -RocketCyberConfPath $ExportPath -RocketCyberConfFile 'old.psd1' -WarningAction SilentlyContinue
            Join-Path -Path $ExportPath -ChildPath 'old.psd1' | Should -Exist
        }

    }

}
