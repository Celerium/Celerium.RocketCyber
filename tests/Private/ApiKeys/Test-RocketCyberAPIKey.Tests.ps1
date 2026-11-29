<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Test-RocketCyberAPIKey.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the Test-RocketCyberAPIKey function

.DESCRIPTION
    Pester tests for the Test-RocketCyberAPIKey function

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
    BeforeEach {
        Add-RocketCyberBaseURI -BaseURI 'https://api.example.org'
        Add-RocketCyberAPIKey -ApiKey 'unit-test-key'
    }

    Context "[ $CommandName ] testing function" {

        It "Makes a single GET request to the /v3/account endpoint & returns the status code" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { [PSCustomObject]@{ StatusCode = 200; StatusDescription = 'OK' } }

            $Result = Test-RocketCyberAPIKey

            $Result.StatusCode | Should -Be 200
            $Result.URI | Should -Be 'https://api.example.org/v3/account'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'GET' -and $Uri -eq 'https://api.example.org/v3/account' -and $Headers['Authorization'] -eq 'Bearer unit-test-key'
            }
        }

        It "A bad API key should return the 401 status code" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Ex = [FakeHttpException]::new('Unauthorized')
                $Ex.Response = [PSCustomObject]@{ StatusCode = 401; StatusDescription = 'Unauthorized'; ReasonPhrase = 'Unauthorized' }
                throw $Ex
            }

            (Test-RocketCyberAPIKey).StatusCode | Should -Be 401
        }

        It "Uses the defined base URI" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { [PSCustomObject]@{ StatusCode = 200; StatusDescription = 'OK' } }
            (Test-RocketCyberAPIKey -BaseUri 'https://gateway.example.org/').URI | Should -Be 'https://gateway.example.org/v3/account'
        }

        It "Writes an error & sends nothing when the API key is not set" {
            Remove-RocketCyberAPIKey
            Test-RocketCyberAPIKey -ErrorAction SilentlyContinue -ErrorVariable TestError
            [bool]$TestError | Should -BeTrue
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

    }

}
