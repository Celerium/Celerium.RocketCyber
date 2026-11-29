<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Remove-RocketCyberAPIKey.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the Remove-RocketCyberAPIKey function

.DESCRIPTION
    Pester tests for the Remove-RocketCyberAPIKey function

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

Describe "Testing [ $CommandName ] function with [ $PesterTestName ]" -Tag @('apiKeys') {
    Context "[ $CommandName ] testing function" {

        It "Should remove the API key variable" {
            Add-RocketCyberAPIKey -ApiKey '12345'
            Remove-RocketCyberAPIKey
            Get-Variable -Name 'RocketCyberModuleApiKey' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Should not remove the API key with -WhatIf" {
            Add-RocketCyberAPIKey -ApiKey '12345'
            Remove-RocketCyberAPIKey -WhatIf
            Get-RocketCyberAPIKey -AsPlainText | Should -Be '12345'
        }

        It "If the API key is already removed a warning should be thrown" {
            Remove-RocketCyberAPIKey -WarningAction SilentlyContinue
            Remove-RocketCyberAPIKey -WarningAction SilentlyContinue -WarningVariable ApiKeyWarning
            [bool]$ApiKeyWarning | Should -BeTrue
        }

    }

}
