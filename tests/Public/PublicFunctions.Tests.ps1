<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: PublicFunctions.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for every public function

.DESCRIPTION
    Pester tests that verify every endpoint in the endpoints.csv file has a public function
    and that each function calls the expected endpoint with the expected method & query parameters

    RocketCyber does not publish an OpenAPI spec, the query parameters of each endpoint are documented
    in the Notes column of the endpoints.csv file (taken from https://api-doc.rocketcyber.com)

    Invoke-RocketCyberRequest is mocked in every test, & Invoke-WebRequest & Invoke-RestMethod are
    mocked to throw, so no real API calls are ever made

.PARAMETER ModuleName
    The name of the local module to import

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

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

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    $Implemented    = (Get-TestEndpointData).Implemented

}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    Mock Invoke-RocketCyberRequest -ModuleName $ModuleName { }
    Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }

    $ModulePath     = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
    $EndpointData   = Get-TestEndpointData

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the [ $BuildTarget ] public functions of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('public') {

    Context "[ endpoints.csv ] tracking" {

        It "Tracks every v3 endpoint of the RocketCyber API documentation" {
            $Expected = @(
                'GET /v3/account', 'GET /v3/agents', 'GET /v3/apps', 'GET /v3/defender', 'GET /v3/events', 'GET /v3/events/summary',
                'GET /v3/firewalls', 'GET /v3/incidents', 'GET /v3/office', 'GET /v3/reportApi', 'GET /v3/suppression/rules', 'GET /v3/suppression/rule/{ruleId}'
            )
            $Tracked = $EndpointData.Rows | Where-Object { $_.Category -ne 'Internal' } | ForEach-Object { "$($_.Method) $($_.EndpointUri)" }
            @($Tracked | Sort-Object) | Should -Be @($Expected | Sort-Object)
        }

        It "Has a function for every endpoint" {
            @($EndpointData.NotImplemented) | Should -BeNullOrEmpty
            @($EndpointData.Rows | Where-Object { $_.Complete -ne 'Yes' }) | Should -BeNullOrEmpty
            $EndpointData.Implemented.Count | Should -Be 12
        }

        It "Only tracks GET endpoints (the RocketCyber API is read-only)" {
            @($EndpointData.Rows | Where-Object { $_.Category -ne 'Internal' -and $_.Method -ne 'GET' }) | Should -BeNullOrEmpty
        }

        It "Targets the v3 API with every endpoint" {
            @($EndpointData.Implemented | Where-Object { $_.endpointUri -notlike '/v3/*' }) | Should -BeNullOrEmpty
        }

        It "Documents the query parameters of every endpoint" {
            @($EndpointData.Implemented | Where-Object { $_.queryNames.Count -eq 0 }) | Should -BeNullOrEmpty
        }

        It "Combines endpoints into one function with parameter sets" {
            $Combined = $EndpointData.Implemented | Group-Object { $_.functionName } | Where-Object { $_.Count -gt 1 }
            @($Combined.Name | Sort-Object) | Should -Be @('Get-RocketCyberEvent', 'Get-RocketCyberSuppressionRule')
            foreach ($Group in $Combined) { $Group.Group | ForEach-Object { $_.parameterSet | Should -Not -BeNullOrEmpty } }
        }

        It "Exports a function for every tracked function" {
            $Exported = (Get-Module -Name $ModuleName).ExportedFunctions.Keys
            foreach ($Function in ($EndpointData.Implemented.functionName | Select-Object -Unique)) { $Exported | Should -Contain $Function }
        }

        It "Tracks every other exported function as Internal" {
            $Tracked = $EndpointData.Implemented.functionName
            $Other = (Get-Module -Name $ModuleName).ExportedFunctions.Keys | Where-Object { $_ -notin $Tracked }
            foreach ($Function in $Other) { $EndpointData.Internal.Function | Should -Contain $Function }
        }

        It "Uses Get- for every GET endpoint" {
            @($EndpointData.Implemented | Where-Object { $_.functionName -notlike 'Get-*' }) | Should -BeNullOrEmpty
        }

    }

    Context "[ <functionName> ] <httpMethod> <endpointUri>" -ForEach $Implemented {

        It "[ <functionName> ] is exported by the module" {
            Get-Command -Name $FunctionName -Module $ModuleName -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
        }

        It "[ <functionName> ] calls the endpoint with the expected request" {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Parameters = Get-TestParameterSet -Command $Command -ParameterSetName $ParameterSet

            & $FunctionName @Parameters > $null

            Should -Invoke Invoke-RocketCyberRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq $HttpMethod -and $ResourceURI -match $PathPattern -and $ResourceURI -notmatch '[{}]'
            }
        }

        It "[ <functionName> ] sends every documented query parameter of the endpoint & nothing else" {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            # The StartDate & EndDate parameters of Get-RocketCyberAgent are a friendly way to send the created parameter
            # & the SourceKey parameter of Get-RocketCyberReport is sent as a header
            $Parameters = Get-TestParameterSet -Command $Command -ParameterSetName $ParameterSet -All -Skip 'StartDate', 'EndDate', 'SourceKey'

            $ExpectedNames = (@($QueryNames) | Sort-Object) -join ','

            & $FunctionName @Parameters > $null

            Should -Invoke Invoke-RocketCyberRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { (@($UriFilter.Keys) | Sort-Object) -join ',' -eq $ExpectedNames }
        }

        It "[ <functionName> ] has -AllResults only when the endpoint is paged" {
            $Command = Get-Command -Name $FunctionName -Module $ModuleName
            $SetInfo = if ($ParameterSet) { $Command.ParameterSets | Where-Object { $_.Name -eq $ParameterSet } } else { $Command.ParameterSets | Select-Object -First 1 }
            ($SetInfo.Parameters.Name -contains 'AllResults') | Should -Be ([bool]$IsPaged)
        }

        It "[ <functionName> ] only sends GET requests & never uses ShouldProcess" {
            $Definition = (Get-Command -Name $FunctionName -Module $ModuleName).Definition
            $Definition | Should -Match "Method\s*=\s*'GET'"
            $Definition | Should -Not -Match 'ShouldProcess'
        }

    }

    Context "[ $ModuleName ] behavior" {

        It "Passes -AllResults to the request" {
            Get-RocketCyberAgent -AllResults > $null
            Should -Invoke Invoke-RocketCyberRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $AllResults -eq $true -and $ResourceURI -eq '/v3/agents' }
        }

        It "Sends array parameters as arrays (repeated keys)" {
            Get-RocketCyberAgent -AccountId 1, 2 -Connectivity online, offline > $null
            Should -Invoke Invoke-RocketCyberRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                ($UriFilter['accountId'] -join ',') -eq '1,2' -and ($UriFilter['connectivity'] -join ',') -eq 'online,offline'
            }
        }

        It "Converts -StartDate & -EndDate to the created date range in UTC" {
            $Start  = [datetime]::new(2025, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc)
            $End    = [datetime]::new(2025, 2, 3, 4, 5, 6, [System.DateTimeKind]::Utc)
            Get-RocketCyberAgent -StartDate $Start -EndDate $End > $null
            Get-RocketCyberAgent -StartDate $Start > $null
            Should -Invoke Invoke-RocketCyberRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $UriFilter['created'] -eq '2025-01-02T03:04:05.000Z|2025-02-03T04:05:06.000Z' -and $UriFilter.Count -eq 1 }
            Should -Invoke Invoke-RocketCyberRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $UriFilter['created'] -eq '2025-01-02T03:04:05.000Z|' }
        }

        It "Does not allow -Created to be mixed with -StartDate" {
            { Get-RocketCyberAgent -Created '2025-01-01|' -StartDate (Get-Date) } | Should -Throw
        }

        It "Sends the IPAddress & MACAddress parameters with their API names" {
            Get-RocketCyberFirewall -IPAddress '10.0.0.1' -MACAddress 'aa:bb' > $null
            Should -Invoke Invoke-RocketCyberRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $UriFilter['ipAddress'] -eq '10.0.0.1' -and $UriFilter['macAddress'] -eq 'aa:bb' }
        }

        It "Gets the event summary with -EventSummary" {
            Get-RocketCyberEvent -EventSummary -AccountId 5 > $null
            Should -Invoke Invoke-RocketCyberRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq '/v3/events/summary' -and $UriFilter['accountId'] -eq 5 -and $UriFilter.Count -eq 1 }
        }

        It "Requires an app ID for the events endpoint" {
            (Get-Command -Name Get-RocketCyberEvent).Parameters['AppId'].ParameterSets['IndexByEvent'].IsMandatory | Should -BeTrue
        }

        It "Gets a single suppression rule by ID & accepts it from the pipeline by property name" {
            [PSCustomObject]@{ id = 42 } | Get-RocketCyberSuppressionRule -UserId 7 > $null
            Should -Invoke Invoke-RocketCyberRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq '/v3/suppression/rule/42' -and $UriFilter['userId'] -eq 7 -and $UriFilter.Count -eq 1 }
        }

        It "Lists the suppression rules without an ID" {
            Get-RocketCyberSuppressionRule -Status active > $null
            Should -Invoke Invoke-RocketCyberRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq '/v3/suppression/rules' -and $UriFilter['status'] -eq 'active' }
        }

        It "Requires the user ID, file type, & item type for a report" {
            $Parameters = (Get-Command -Name Get-RocketCyberReport).Parameters
            foreach ($Name in 'UserId', 'FileType', 'ItemType') { $Parameters[$Name].Attributes.Where({ $_ -is [System.Management.Automation.ParameterAttribute] }).Mandatory | Should -Contain $true }
            $Parameters['ItemType'].Attributes.Where({ $_ -is [System.Management.Automation.ValidateSetAttribute] }).ValidValues | Should -Be @('incidents', 'agents', 'firewalls', 'events', 'suppressionRules')
        }

        It "Sends the report request without a source-key header by default" {
            Get-RocketCyberReport -UserId 8 -FileType json -ItemType suppressionRules > $null
            Should -Invoke Invoke-RocketCyberRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'GET' -and $ResourceURI -eq '/v3/reportApi' -and $null -eq $Headers -and
                $UriFilter['userId'] -eq 8 -and $UriFilter['fileType'] -eq 'json' -and $UriFilter['itemType'] -eq 'suppressionRules' -and $UriFilter.Count -eq 3
            }
        }

        It "Sends -SourceKey as the source-key header, not as a query parameter, & keeps it out of the debug variable" {
            Get-RocketCyberReport -UserId 8 -FileType csv -ItemType events -AppId 5 -IPAddress '64*' -SourceKey 'unit-test-source' > $null
            Should -Invoke Invoke-RocketCyberRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Headers['source-key'] -eq 'unit-test-source' -and -not $UriFilter.ContainsKey('sourceKey') -and $UriFilter['appId'] -eq 5 -and $UriFilter['ipAddress'] -eq '64*'
            }
            (Get-Variable -Name 'Get_RocketCyberReport_Parameters' -Scope Global -ValueOnly).Headers['source-key'] | Should -Be '*******'
        }

        It "Accepts the account ID from the pipeline" {
            12345 | Get-RocketCyberAccount > $null
            Should -Invoke Invoke-RocketCyberRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq '/v3/account' -and $UriFilter['accountId'] -eq 12345 }
        }

        It "Sends switches such as -Details as switch values (sent as true\false)" {
            Get-RocketCyberAccount -Details > $null
            Should -Invoke Invoke-RocketCyberRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { [bool]$UriFilter['details'] -eq $true }
        }

        It "Validates the allowed values" {
            { Get-RocketCyberIncident -Status 'notValid' } | Should -Throw
            { Get-RocketCyberAgent -PageSize 1001 } | Should -Throw
        }

        It "Keeps the 1.x short aliases of the public functions" {
            foreach ($Name in 'Account', 'Agent', 'App', 'Defender', 'Event', 'Firewall', 'Incident', 'Office', 'Report', 'SuppressionRule') {
                (Get-Alias -Name "Get-RC$Name").ResolvedCommandName | Should -Be "Get-RocketCyber$Name"
            }
        }

        It "Every alias points to an exported function" {
            $Aliases = (Get-Module -Name $ModuleName).ExportedAliases
            foreach ($Name in $Aliases.Keys) { (Get-Module -Name $ModuleName).ExportedFunctions.Keys | Should -Contain $Aliases[$Name].ReferencedCommand.Name }
        }

    }

}

Describe "Testing that nothing in the repository sends a write request with [ $PesterTestName ]" -Tag @('public', 'writeSafety') {

    BeforeAll {
        $RootPath       = Get-TestRootPath
        $ModuleFiles    = @(Get-ChildItem -Path $ModulePath -Include '*.ps1', '*.psm1' -Recurse)
        $Scripts        = @(Get-ChildItem -Path (Join-Path -Path $RootPath -ChildPath 'examples') -Filter '*.ps1' -File -Recurse) + @(Get-ChildItem -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'tests') -ChildPath 'Live') -Filter '*.ps1' -File)
    }

    It "Only the request & test functions call the web cmdlets" {
        $Callers = foreach ($File in $ModuleFiles) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
            $Calls = $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -in 'Invoke-WebRequest', 'Invoke-RestMethod', 'Invoke-Expression', 'iex' }, $true)
            if ($Calls) { $File.Name }
        }

        if ($BuildTarget -eq 'built') { $Callers | Should -Be "$ModuleName.psm1" }
        else { $Callers | Sort-Object | Should -Be @('Invoke-RocketCyberRequest.ps1', 'Test-RocketCyberAPIKey.ps1') }
    }

    It "Every request in the module uses the GET method" {
        $Hits = foreach ($File in $ModuleFiles) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
            $Hashtables = $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.HashtableAst] }, $true)
            foreach ($Hashtable in $Hashtables) {
                foreach ($Pair in $Hashtable.KeyValuePairs) {
                    if ($Pair.Item1.Extent.Text.Trim('"', "'") -eq 'Method') {
                        $Value = $Pair.Item2.Extent.Text.Trim().Trim('"', "'")
                        if ($Value -notin 'GET', '$Method') { "$($File.Name)=$Value" }
                    }
                }
            }
        }
        $Hits | Should -BeNullOrEmpty
    }

    It "The example scripts & the live tests never send a request with a method other than GET" {
        $Scripts.Count | Should -BeGreaterThan 3
        $Hits = foreach ($Script in $Scripts) {
            $Text = [System.IO.File]::ReadAllText($Script.FullName)
            if ($Text -match '(?i)-Method\s+[''"]?(POST|PUT|PATCH|DELETE)') { $Script.Name }
        }
        $Hits | Should -BeNullOrEmpty
    }

}
