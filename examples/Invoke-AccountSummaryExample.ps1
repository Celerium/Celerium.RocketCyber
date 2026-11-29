<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Invoke-AccountSummaryExample.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-21
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Creates a summary of the agents, firewalls, incidents, & suppression rules of a RocketCyber account

.DESCRIPTION
    The Invoke-AccountSummaryExample script creates a summary of a RocketCyber account
    with the number of agents (online & offline), firewalls, open incidents, & active suppression rules

    Only the totalCount of each endpoint is needed, so every request asks for a single item

    Every request is a read-only GET request

    The base URI & API key can be defined with the parameters, the Add-RocketCyberBaseURI &
    Add-RocketCyberAPIKey cmdlets, a saved configuration (Export-RocketCyberModuleSettings), or the
    ROCKETCYBER_BASE_URI & ROCKETCYBER_API_KEY environment variables

.PARAMETER BaseUri
    The base URI of the RocketCyber API

    By default the base URI that is already defined is used, otherwise https://api-us.rocketcyber.com

.PARAMETER ApiKey
    The RocketCyber API key as a SecureString

.PARAMETER AccountId
    Only creates a summary of the defined account

    By default every account that the API key can access is used

.PARAMETER Path
    Saves the summary to the defined CSV file

.EXAMPLE
    .\Invoke-AccountSummaryExample.ps1

    Returns a summary of every account using the base URI & API key that are already defined

.EXAMPLE
    .\Invoke-AccountSummaryExample.ps1 -ApiKey (Read-Host -AsSecureString) -AccountId 12345 -Path .\AccountSummary.csv -Verbose

    Returns a summary of account 12345 & saves it to a CSV file

.INPUTS
    N/A

.OUTPUTS
    PSCustomObject

.LINK
    https://github.com/Celerium/Celerium.RocketCyber

#>

#Requires -Version 5.1

#Region     [ Parameters ]

    [CmdletBinding()]
    param (
        [Parameter()]
        [string]$BaseUri,

        [Parameter()]
        [securestring]$ApiKey,

        [Parameter()]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$AccountId,

        [Parameter()]
        [string]$Path
    )

#EndRegion  [ Parameters ]

    Write-Verbose ''
    Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
    Write-Verbose ''
    Write-Verbose " - (0/2) - $(Get-Date -Format MM-dd-HH:mm) - Setting up prerequisites"

#Region     [ Prerequisites ]

    Import-Module Celerium.RocketCyber -MinimumVersion 2.0.0 -Verbose:$false

    try {

        if ($BaseUri) { Add-RocketCyberBaseURI -BaseURI $BaseUri }
        elseif (-not (Get-RocketCyberBaseURI -WarningAction SilentlyContinue)) { Add-RocketCyberBaseURI }

        if ($ApiKey) { Add-RocketCyberAPIKey -ApiKeySecureString $ApiKey }

        if ((Test-RocketCyberAPIKey -ErrorAction Stop).StatusCode -ne 200) {
            throw "The RocketCyber base uri or API key is not correct. Run Add-RocketCyberBaseURI & Add-RocketCyberAPIKey to set them"
        }

    }
    catch {
        Write-Error $_
        exit 1
    }

    $Filter = @{}
    if ($AccountId) { $Filter['AccountId'] = $AccountId }

#EndRegion  [ Prerequisites ]

    Write-Verbose " - (1/2) - $(Get-Date -Format MM-dd-HH:mm) - Getting the account counts"

#Region     [ Summary ]

    $Account = Get-RocketCyberAccount @Filter

    $Summary = [PSCustomObject]@{
        Account                 = $Account.name
        AccountPath             = $Account.accountPath
        Customers               = @($Account.customers).Count
        Agents                  = [int](Get-RocketCyberAgent @Filter -PageSize 1).totalCount
        AgentsOnline            = [int](Get-RocketCyberAgent @Filter -Connectivity online -PageSize 1).totalCount
        AgentsOffline           = [int](Get-RocketCyberAgent @Filter -Connectivity offline -PageSize 1).totalCount
        Firewalls               = [int](Get-RocketCyberFirewall @Filter -PageSize 1).totalCount
        OpenIncidents           = [int](Get-RocketCyberIncident @Filter -Status open -PageSize 1).totalCount
        ActiveSuppressionRules  = [int](Get-RocketCyberSuppressionRule @Filter -Status active -PageSize 1).totalCount
    }

#EndRegion  [ Summary ]

    Write-Verbose " - (2/2) - $(Get-Date -Format MM-dd-HH:mm) - Done"

#Region     [ Output ]

    if ($Path) { $Summary | Export-Csv -Path $Path -NoTypeInformation }

    $Summary

#EndRegion  [ Output ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''
