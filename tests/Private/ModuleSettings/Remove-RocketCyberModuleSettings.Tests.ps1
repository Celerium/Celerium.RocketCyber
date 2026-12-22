<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Remove-RocketCyberModuleSettings.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the Remove-RocketCyberModuleSettings function

.DESCRIPTION
    Pester tests for the Remove-RocketCyberModuleSettings function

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

        It "No configuration should throw a warning" {
            Remove-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -WarningAction SilentlyContinue -WarningVariable ModuleSettingsWarning
            [bool]$ModuleSettingsWarning | Should -BeTrue
        }

        It "Saved configuration should be removed & the variables kept" {
            Export-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -WarningAction SilentlyContinue
            Remove-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath > $null

            $ExportPath | Should -Not -Exist
            Get-RocketCyberBaseURI | Should -Not -BeNullOrEmpty
            Get-RocketCyberAPIKey | Should -Not -BeNullOrEmpty
        }

        It "Saved configuration & variables should be removed with -AndVariables" {
            Export-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -WarningAction SilentlyContinue
            Remove-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -AndVariables > $null

            $ExportPath | Should -Not -Exist
            Get-Variable -Name 'RocketCyberModuleBaseUri' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            Get-Variable -Name 'RocketCyberModuleApiKey' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Nothing is removed with -WhatIf" {
            Export-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -WarningAction SilentlyContinue
            Remove-RocketCyberModuleSettings -RocketCyberConfigPath $ExportPath -AndVariables -WhatIf

            $ExportPath | Should -Exist
            Get-RocketCyberAPIKey -AsPlainText | Should -Be '12345'
        }

        It "Does not remove the folder or call the variable removal functions with -WhatIf & -AndVariables" {
            $WhatIfPath = Join-Path -Path $TestDrive -ChildPath 'WhatIfSettings'
            New-Item -Path $WhatIfPath -ItemType Directory -Force > $null
            Mock Remove-RocketCyberAPIKey -ModuleName $ModuleName { }
            Mock Remove-RocketCyberBaseURI -ModuleName $ModuleName { }

            Remove-RocketCyberModuleSettings -RocketCyberConfigPath $WhatIfPath -AndVariables -WhatIf *> $null

            $WhatIfPath | Should -Exist
            Should -Invoke Remove-RocketCyberAPIKey -ModuleName $ModuleName -Times 0 -Exactly
            Should -Invoke Remove-RocketCyberBaseURI -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Removes the folder & calls the variable removal functions with -AndVariables" {
            $RemovePath = Join-Path -Path $TestDrive -ChildPath 'RemoveSettings'
            New-Item -Path $RemovePath -ItemType Directory -Force > $null
            Mock Remove-RocketCyberAPIKey -ModuleName $ModuleName { }
            Mock Remove-RocketCyberBaseURI -ModuleName $ModuleName { }

            Remove-RocketCyberModuleSettings -RocketCyberConfigPath $RemovePath -AndVariables | Out-Null

            $RemovePath | Should -Not -Exist
            Should -Invoke Remove-RocketCyberAPIKey -ModuleName $ModuleName -Times 1 -Exactly
            Should -Invoke Remove-RocketCyberBaseURI -ModuleName $ModuleName -Times 1 -Exactly
        }

    }

}
