<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Live.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Optional read-only integration tests against the real RocketCyber API

.DESCRIPTION
    Pester tests that make real GET requests against the RocketCyber (v3) API

    These tests are tagged with 'Live' and are excluded by default. They are skipped unless
    the following environment variables are set:

        ROCKETCYBER_API_KEY     A RocketCyber API key
        ROCKETCYBER_BASE_URI    Optional, by default https://api-us.rocketcyber.com is used

    The report test (Get-RocketCyberReport) also needs:

        ROCKETCYBER_USER_ID             The RocketCyber user ID the report is created for (the test is skipped without it)
        ROCKETCYBER_REPORT_SOURCE_KEY   Optional, the console report key sent as the source-key header

    The RocketCyber API is read-only, every request is a GET request. The number of requests
    is kept small (single item pages) to stay well below the rate limits. Tests that need data
    (an agent, an incident, a suppression rule, etc.) are skipped when the account does not have any

.PARAMETER ModuleName
    The name of the local module to import

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.EXAMPLE
    .\build\Invoke-PesterTests.ps1 -Version 2.0.0 -IncludeTag Live -ExcludeTag Online

    Runs only the live tests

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
    $PesterTestName     = (Get-Item -Path $PSCommandPath).Name
    $LiveConfigured     = [bool]$env:ROCKETCYBER_API_KEY
    $ReportConfigured   = [bool]$env:ROCKETCYBER_USER_ID
}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    if ($env:ROCKETCYBER_API_KEY) {
        Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget -KeepEnvironment
        if (-not $env:ROCKETCYBER_BASE_URI) { Add-RocketCyberBaseURI }
    }

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the live read-only functions of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('Live') -Skip:(-not $LiveConfigured) {

    Context "Authentication" {

        It "Test-RocketCyberAPIKey returns a 200 status code" {
            (Test-RocketCyberAPIKey).StatusCode | Should -Be 200
        }

        It "Rejects an invalid API key with a 401 status code" {
            $Saved = Get-RocketCyberAPIKey
            try {
                Add-RocketCyberAPIKey -ApiKey 'invalid'
                { Get-RocketCyberApp -WarningAction SilentlyContinue } | Should -Throw '*401*'
            }
            finally { Add-RocketCyberAPIKey -ApiKeySecureString $Saved }
        }

    }

    Context "Read-only endpoints" {

        It "Get-RocketCyberAccount returns the account" {
            $Account = Get-RocketCyberAccount
            $Account.PSObject.Properties.Name | Should -Contain 'name'
        }

        It "Get-RocketCyberAgent returns the requested page" {
            $Response = Get-RocketCyberAgent -PageSize 1 -Page 2
            $Response.PSObject.Properties.Name | Should -Contain 'totalPages'
            @($Response.data).Count | Should -BeLessOrEqual 1
            if ($Response.totalCount -ge 2) { $Response.currentPage | Should -Be 2 }
        }

        It "Get-RocketCyberApp, Get-RocketCyberDefender, Get-RocketCyberOffice, & the event summary return without an error" {
            (Get-RocketCyberApp).PSObject.Properties.Name | Should -Contain 'data'
            { Get-RocketCyberDefender } | Should -Not -Throw
            { Get-RocketCyberOffice } | Should -Not -Throw
            { Get-RocketCyberEvent -EventSummary } | Should -Not -Throw
        }

        It "Get-RocketCyberFirewall & Get-RocketCyberIncident return a single item page" {
            @((Get-RocketCyberFirewall -PageSize 1).data).Count | Should -BeLessOrEqual 1
            @((Get-RocketCyberIncident -PageSize 1).data).Count | Should -BeLessOrEqual 1
        }

        It "Get-RocketCyberEvent returns the events of an app" {
            $App = @((Get-RocketCyberApp).data) | Select-Object -First 1
            if (-not $App) { Set-ItResult -Skipped -Because 'the account does not have an app'; return }
            (Get-RocketCyberEvent -AppId $App.id -PageSize 1).PSObject.Properties.Name | Should -Contain 'data'
        }

        It "Get-RocketCyberSuppressionRule lists the rules & gets a single rule" {
            $Rule = @((Get-RocketCyberSuppressionRule -PageSize 1).data) | Select-Object -First 1
            if (-not $Rule) { Set-ItResult -Skipped -Because 'the account does not have a suppression rule'; return }
            if (-not $Rule.modifiedBy) { Set-ItResult -Skipped -Because 'the suppression rule does not have a modifiedBy user ID'; return }
            # The single rule endpoint requires a user ID, the user that last modified the rule is used
            (Get-RocketCyberSuppressionRule -ID $Rule.id -UserId $Rule.modifiedBy).PSObject.Properties.Name | Should -Not -BeNullOrEmpty
        }

        It "Get-RocketCyberReport returns a JSON report of the suppression rules" -Skip:(-not $ReportConfigured) {
            # A single request for the smallest report (suppression rules as JSON). Only the shape of the
            # response is checked, the report contents are never written to the output
            $ReportParams = @{ UserId = $env:ROCKETCYBER_USER_ID; FileType = 'json'; ItemType = 'suppressionRules' }
            if ($env:ROCKETCYBER_REPORT_SOURCE_KEY) { $ReportParams['SourceKey'] = $env:ROCKETCYBER_REPORT_SOURCE_KEY }

            $Report = Get-RocketCyberReport @ReportParams -WarningAction SilentlyContinue
            $null -ne $Report | Should -BeTrue -Because 'the report request should return a response'
        }

        It "-AllResults requests every page" {
            $Total = (Get-RocketCyberSuppressionRule -PageSize 1).totalCount
            if ($Total -lt 2) { Set-ItResult -Skipped -Because 'the account has fewer than two suppression rules'; return }
            # A page size of half the total makes exactly two or three requests
            $All = Get-RocketCyberSuppressionRule -PageSize ([Math]::Min(1000, [Math]::Ceiling($Total / 2))) -AllResults
            @($All.data).Count | Should -Be $Total
            @($All.data.id | Select-Object -Unique).Count | Should -Be $Total
        }

    }

}
