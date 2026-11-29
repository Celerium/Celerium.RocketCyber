<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Add-RocketCyberBaseURI.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the Add-RocketCyberBaseURI function

.DESCRIPTION
    Pester tests for the Add-RocketCyberBaseURI function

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

Describe "Testing [ $CommandName ] function with [ $PesterTestName ]" -Tag @('baseUri') {
    Context "[ $CommandName ] testing function" {

        It "Has the 1.x aliases" {
            foreach ($Alias in 'Add-RCBaseUri', 'Set-RCBaseUri', 'Set-RocketCyberBaseURI') {
                (Get-Alias -Name $Alias).ResolvedCommandName | Should -Be 'Add-RocketCyberBaseURI'
            }
        }

        It "Without parameters should use the default URI" {
            Add-RocketCyberBaseURI
            Get-RocketCyberBaseURI | Should -Be 'https://api-us.rocketcyber.com'
        }

        It "Should accept a value from the pipeline" {
            'https://celerium.org' | Add-RocketCyberBaseURI
            Get-RocketCyberBaseURI | Should -Be 'https://celerium.org'
        }

        It "With parameter -DataCenter <DataCenter> should use <Expected>" -ForEach @(
            @{ DataCenter = 'US'; Expected = 'https://api-us.rocketcyber.com' }
            @{ DataCenter = 'EU'; Expected = 'https://api-eu.rocketcyber.com' }
        ) {
            Add-RocketCyberBaseURI -DataCenter $DataCenter
            Get-RocketCyberBaseURI | Should -Be $Expected
        }

        It "With invalid parameter value -DataCenter Space should return an error" {
            { Add-RocketCyberBaseURI -DataCenter Space } | Should -Throw
        }

        It "Removes the trailing forward slash & the 1.x /v3 API path" {
            Add-RocketCyberBaseURI -BaseURI 'https://api-us.rocketcyber.com/v3/'
            Get-RocketCyberBaseURI | Should -Be 'https://api-us.rocketcyber.com'
        }

        It "Only accepts an absolute https URI" {
            { Add-RocketCyberBaseURI -BaseURI 'http://api-us.rocketcyber.com' } | Should -Throw '*https*'
            { Add-RocketCyberBaseURI -BaseURI 'api-us.rocketcyber.com' } | Should -Throw '*https*'
        }

    }

}
