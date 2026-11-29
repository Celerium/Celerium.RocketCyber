<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Invoke-RocketCyberRequest.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the Invoke-RocketCyberRequest function

.DESCRIPTION
    Pester tests for the Invoke-RocketCyberRequest function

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
    BeforeAll {

        Add-RocketCyberBaseURI -BaseURI 'https://api.example.org'
        Add-RocketCyberAPIKey -ApiKey 'unit-test-key'

        function New-FakeResponse {
            param ([string]$Content, [string]$ContentType = 'application/json; charset=utf-8')
            [PSCustomObject]@{
                StatusCode          = 200
                Headers             = @{ 'Content-Type' = $ContentType }
                RawContentStream    = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes($Content))
            }
        }

        function New-PagedResponse {
            # Creates a paged response such as the /v3/agents endpoint returns
            param ([int]$Page, [int]$TotalPages)
            $Body = [ordered]@{
                totalCount  = $TotalPages * 2
                currentPage = $Page
                totalPages  = $TotalPages
                dataCount   = 2
                data        = @( @{ id = "$Page-a" }, @{ id = "$Page-b" } )
            }
            New-FakeResponse -Content ($Body | ConvertTo-Json -Depth 5 -Compress)
        }

        function New-HttpError {
            param ([int]$Status, [hashtable]$Headers = @{})
            $Ex = [FakeHttpException]::new('failed')
            $Ex.Response = [PSCustomObject]@{ StatusCode = $Status; Headers = $Headers }
            return $Ex
        }

    }

    AfterEach {
        Add-RocketCyberBaseURI -BaseURI 'https://api.example.org'
        Add-RocketCyberAPIKey -ApiKey 'unit-test-key'
    }

    Context "[ $CommandName ] request building" {

        BeforeEach {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeResponse -Content '{"name":"Account"}' }
        }

        It "Only allows the GET method" {
            $Attribute = (Get-Command Invoke-RocketCyberRequest).Parameters['Method'].Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateSetAttribute] }
            $Attribute.ValidValues | Should -Be @('GET')
            { Invoke-RocketCyberRequest -Method POST -ResourceURI '/v3/account' } | Should -Throw
        }

        It "Has the 1.x alias" {
            (Get-Alias -Name Invoke-RCRequest).ResolvedCommandName | Should -Be 'Invoke-RocketCyberRequest'
        }

        It "Throws when the API key is not set" {
            Remove-RocketCyberAPIKey
            { Invoke-RocketCyberRequest -ResourceURI '/v3/account' } | Should -Throw '*Add-RocketCyberAPIKey*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Sends a GET request with bearer authentication, the user agent, & the query string" {
            Invoke-RocketCyberRequest -ResourceURI '/v3/agents' -UriFilter @{ page = 2; pageSize = 10 } > $null

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'GET' -and "$Uri" -eq 'https://api.example.org/v3/agents?page=2&pageSize=10' -and
                $Headers['Authorization'] -eq 'Bearer unit-test-key' -and $Headers['Accept'] -eq 'application/json' -and $UserAgent -match '^Celerium.RocketCyber/'
            }
        }

        It "Adds a missing leading slash to the resource uri" {
            Invoke-RocketCyberRequest -ResourceURI 'v3/account' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { "$Uri" -eq 'https://api.example.org/v3/account' }
        }

        It "Sends additional headers but never overwrites the Authorization header & masks them in the debug variable" {
            Invoke-RocketCyberRequest -ResourceURI '/v3/reportApi' -Headers @{ 'source-key' = 'unit-test-source'; 'Authorization' = 'other' } > $null

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Headers['source-key'] -eq 'unit-test-source' -and $Headers['Authorization'] -eq 'Bearer unit-test-key'
            }
            $DebugValue = Get-Variable -Name 'Invoke_RocketCyberRequest_Parameters' -Scope Global -ValueOnly
            $DebugValue.Headers['source-key'] | Should -Be '*******'
            $DebugValue.Headers['Accept'] | Should -Be 'application/json'
        }

        It "Does not store the API key in the debug variable" {
            Invoke-RocketCyberRequest -ResourceURI '/v3/account' > $null
            $DebugValue = Get-Variable -Name 'Invoke_RocketCyberRequest_Parameters' -Scope Global -ValueOnly
            $DebugValue.Headers['Authorization'] | Should -Be 'Bearer *******'
            ($DebugValue.Headers.Values -join ' ') | Should -Not -Match 'unit-test-key'
        }

    }

    Context "[ $CommandName ] response handling" {

        It "Returns the full paged response" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-PagedResponse -Page 1 -TotalPages 3 }
            $Result = Invoke-RocketCyberRequest -ResourceURI '/v3/agents'
            $Result.totalPages | Should -Be 3
            @($Result.data).Count | Should -Be 2
        }

        It "Returns an object response as is" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeResponse -Content '{"health":{"a":1},"risk":{"b":2}}' }
            $Result = Invoke-RocketCyberRequest -ResourceURI '/v3/defender'
            $Result.health.a | Should -Be 1
            $Result.risk.b | Should -Be 2
        }

        It "Returns the items of an array response" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeResponse -Content '[{"id":1},{"id":2}]' }
            @(Invoke-RocketCyberRequest -ResourceURI '/v3/example').id | Should -Be @(1, 2)
        }

        It "Returns an empty object for an empty response" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeResponse -Content '' }
            Invoke-RocketCyberRequest -ResourceURI '/v3/account' | Should -BeOfType [System.Management.Automation.PSCustomObject]
        }

        It "Returns text responses as a string" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeResponse -Content 'OK' -ContentType 'text/plain' }
            Invoke-RocketCyberRequest -ResourceURI '/v3/example' | Should -Be 'OK'
        }

        It "Decodes non ASCII characters as UTF-8" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeResponse -Content ('{"name":"Caf' + [char]0x00E9 + '"}') -ContentType 'application/json' }
            (Invoke-RocketCyberRequest -ResourceURI '/v3/account').name | Should -Be ('Caf' + [char]0x00E9)
        }

    }

    Context "[ $CommandName ] paging" {

        BeforeEach {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Page = if ("$Uri" -match '[?&]page=(\d+)') { [int]$Matches[1] } else { 1 }
                New-PagedResponse -Page $Page -TotalPages 3
            }
        }

        It "Returns only the first page by default" {
            @((Invoke-RocketCyberRequest -ResourceURI '/v3/agents').data).Count | Should -Be 2
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Requests every page with -AllResults (the 1.x version requested the same page again)" {
            $Result = Invoke-RocketCyberRequest -ResourceURI '/v3/agents' -UriFilter @{ pageSize = 2 } -AllResults

            $Result.data.id | Should -Be @('1-a', '1-b', '2-a', '2-b', '3-a', '3-b')
            $Result.totalCount | Should -Be 6
            $Result.dataCount | Should -Be 6
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
            foreach ($Page in 1..3) {
                Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { "$Uri" -eq "https://api.example.org/v3/agents?page=$Page&pageSize=2" }
            }
        }

        It "Starts at the page query parameter" {
            @((Invoke-RocketCyberRequest -ResourceURI '/v3/agents' -UriFilter @{ page = 2 } -AllResults).data).Count | Should -Be 4
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
        }

        It "Stops when the response does not have pages" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeResponse -Content '{"totalCount":2,"data":[{"id":1},{"id":2}]}' }
            @((Invoke-RocketCyberRequest -ResourceURI '/v3/apps' -AllResults).data).Count | Should -Be 2
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Stops when there are no pages" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeResponse -Content '{"totalCount":0,"currentPage":1,"totalPages":0,"dataCount":0,"data":[]}' }
            $Result = Invoke-RocketCyberRequest -ResourceURI '/v3/agents' -AllResults
            $Result.totalCount | Should -Be 0
            @($Result.data).Count | Should -Be 0
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

    }

    Context "[ $CommandName ] error handling" {

        It "Does not retry a [ <Status> ] response" -ForEach @(
            @{ Status = 400; Message = '*400*' }
            @{ Status = 401; Message = '*401*Unauthorized*' }
            @{ Status = 403; Message = '*403*Forbidden*' }
            @{ Status = 404; Message = '*404*not found*' }
        ) {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw (New-HttpError -Status $Status) }
            { Invoke-RocketCyberRequest -ResourceURI '/v3/account' -WarningAction SilentlyContinue } | Should -Throw $Message
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Retries a [ <_> ] response & then succeeds" -ForEach 429, 502, 503, 504 {
            $Script:Attempt = 0
            $Status = $_
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Script:Attempt++
                if ($Script:Attempt -lt 2) { throw (New-HttpError -Status $Status) }
                New-FakeResponse -Content '{"name":"Account"}'
            }

            (Invoke-RocketCyberRequest -ResourceURI '/v3/account' -WarningAction SilentlyContinue).name | Should -Be 'Account'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Stops after the maximum number of retries" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw (New-HttpError -Status 503) }
            { Invoke-RocketCyberRequest -ResourceURI '/v3/account' -WarningAction SilentlyContinue } | Should -Throw '*Maximum retry attempts*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

        It "Honors the Retry-After header when rate limited" {
            $Script:Attempt = 0
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Script:Attempt++
                if ($Script:Attempt -lt 2) { throw (New-HttpError -Status 429 -Headers @{ 'Retry-After' = '7' }) }
                New-FakeResponse -Content '{"name":"Account"}'
            }

            Invoke-RocketCyberRequest -ResourceURI '/v3/account' -WarningAction SilentlyContinue > $null
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Seconds -eq 7 }
        }

        It "Uses the API error detail in the exception message" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Record = [System.Management.Automation.ErrorRecord]::new((New-HttpError -Status 400), 'BadRequest', 'InvalidOperation', $null)
                $Record.ErrorDetails = [System.Management.Automation.ErrorDetails]::new('{"message":"The appId value is not valid"}')
                throw $Record
            }
            { Invoke-RocketCyberRequest -ResourceURI '/v3/events' -WarningAction SilentlyContinue } | Should -Throw '*The appId value is not valid*'
        }

    }

}
