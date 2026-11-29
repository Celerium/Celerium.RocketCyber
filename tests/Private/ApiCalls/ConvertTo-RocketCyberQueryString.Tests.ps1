<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: ConvertTo-RocketCyberQueryString.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the ConvertTo-RocketCyberQueryString function

.DESCRIPTION
    Pester tests for the ConvertTo-RocketCyberQueryString function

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
    Context "[ $CommandName ] query string conversion" {

        It "Has the 1.x alias" {
            (Get-Alias -Name ConvertTo-RCQueryString).ResolvedCommandName | Should -Be 'ConvertTo-RocketCyberQueryString'
        }

        It "Returns an empty string when there are no parameters" {
            ConvertTo-RocketCyberQueryString -UriFilter @{} | Should -BeExactly ''
            ConvertTo-RocketCyberQueryString | Should -BeExactly ''
        }

        It "Returns sorted key value pairs" {
            ConvertTo-RocketCyberQueryString -UriFilter @{ pageSize = 10; accountId = 123 } | Should -BeExactly 'accountId=123&pageSize=10'
        }

        It "Skips null values" {
            ConvertTo-RocketCyberQueryString -UriFilter @{ pageSize = 10; hostname = $null } | Should -BeExactly 'pageSize=10'
        }

        It "Sends arrays as repeated keys" {
            ConvertTo-RocketCyberQueryString -UriFilter @{ accountId = [int64[]](1, 2); connectivity = 'online', 'offline' } | Should -BeExactly 'accountId=1&accountId=2&connectivity=online&connectivity=offline'
        }

        It "Sends booleans & switches as lowercase values" {
            ConvertTo-RocketCyberQueryString -UriFilter @{ details = [switch]$true; config = $false } | Should -BeExactly 'config=false&details=true'
        }

        It "Converts dates to UTC" {
            $Date = [datetime]::new(2025, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc)
            ConvertTo-RocketCyberQueryString -UriFilter @{ createdAt = $Date } | Should -BeExactly 'createdAt=2025-01-02T03%3A04%3A05.000Z'
        }

        It "Url encodes keys & values, including the date range separator" {
            ConvertTo-RocketCyberQueryString -UriFilter @{ title = 'GW Tech & Co/Lab'; dates = '2022-05-09|2022-05-10' } | Should -BeExactly 'dates=2022-05-09%7C2022-05-10&title=GW%20Tech%20%26%20Co%2FLab'
        }

        It "Uses the invariant culture for numbers" {
            ConvertTo-RocketCyberQueryString -UriFilter @{ ratio = 1.5 } | Should -BeExactly 'ratio=1.5'
        }

    }

}
