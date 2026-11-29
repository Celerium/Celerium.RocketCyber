<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Get-RocketCyberUriParameter.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the Get-RocketCyberUriParameter function

.DESCRIPTION
    Pester tests for the Get-RocketCyberUriParameter function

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

Describe "Testing [ $CommandName ] function with [ $PesterTestName ]" -Tag @('apiCalls') {
    Context "[ $CommandName ] parameter filtering" {

        It "Removes the common & module parameters" {
            $Result = Get-RocketCyberUriParameter -BoundParameter @{ AccountId = 1; Verbose = $true; AllResults = [switch]$true; ErrorAction = 'Stop' }
            @($Result.Keys) | Should -Be @('accountId')
        }

        It "Removes the excluded parameters" {
            $Result = Get-RocketCyberUriParameter -BoundParameter @{ ID = 5; AccountId = 1 } -Exclude 'ID'
            @($Result.Keys) | Should -Be @('accountId')
        }

        It "Lowercases the first letter of PascalCase names & whole uppercase names" {
            $Result = Get-RocketCyberUriParameter -BoundParameter @{ PageSize = 10; ID = 'a'; OS = 'Windows'; IP = '1.1.1.1' }
            @($Result.Keys | Sort-Object) | Should -Be @('id', 'ip', 'os', 'pageSize')
        }

        It "Uses the name map" {
            $Result = Get-RocketCyberUriParameter -BoundParameter @{ MACAddress = 'aa' } -NameMap @{ MACAddress = 'macAddress' }
            $Result['macAddress'] | Should -Be 'aa'
        }

        It "Keeps the values" {
            $Result = Get-RocketCyberUriParameter -BoundParameter @{ AccountId = [int64[]](1, 2) }
            $Result['accountId'] | Should -Be @(1, 2)
        }

    }

}
