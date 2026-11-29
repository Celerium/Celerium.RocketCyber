---
document type: module
Help Version: 1.0.0.0
HelpInfoUri: 
Locale: en-US
Module Guid: c120999c-013c-4aca-8d8b-43bbba7c9a40
Module Name: Celerium.RocketCyber
PlatyPS schema version: 2024-05-01
title: Celerium.RocketCyber Module
parent: Home
---

# Celerium.RocketCyber Module

## Description

This module provides a PowerShell wrapper for the RocketCyber (Kaseya managed SOC) REST API (v3). The RocketCyber cloud platform identifies malicious and suspicious activity that evades traditional cyber defenses and delivers round-the-clock monitoring to detect and respond to threats across endpoints, networks and cloud attack vectors. The RocketCyber API is read-only, every function is a Get-RocketCyber* function that sends GET requests

## Celerium.RocketCyber

### [Add-RocketCyberAPIKey](site/Internal/Add-RocketCyberAPIKey.md)

Sets the API key used to authenticate all API calls

### [Add-RocketCyberBaseURI](site/Internal/Add-RocketCyberBaseURI.md)

Sets the base URI for the RocketCyber API connection

### [ConvertTo-RocketCyberQueryString](site/Internal/ConvertTo-RocketCyberQueryString.md)

Converts uri filter parameters into a query string

### [Export-RocketCyberModuleSettings](site/Internal/Export-RocketCyberModuleSettings.md)

Exports the RocketCyber BaseURI & API key information to file

### [Get-RocketCyberAccount](site/Account/Get-RocketCyberAccount.md)

Gets account information from the RocketCyber API

### [Get-RocketCyberAgent](site/Agents/Get-RocketCyberAgent.md)

Gets RocketCyber agents from an account

### [Get-RocketCyberAPIKey](site/Internal/Get-RocketCyberAPIKey.md)

Gets the RocketCyber API key

### [Get-RocketCyberApp](site/Apps/Get-RocketCyberApp.md)

Gets an accounts apps from the RocketCyber API

### [Get-RocketCyberBaseURI](site/Internal/Get-RocketCyberBaseURI.md)

Shows the RocketCyber base URI

### [Get-RocketCyberDefender](site/Defender/Get-RocketCyberDefender.md)

Gets defender information from the RocketCyber API

### [Get-RocketCyberEvent](site/Events/Get-RocketCyberEvent.md)

Gets app event information from the RocketCyber API

### [Get-RocketCyberFirewall](site/Firewalls/Get-RocketCyberFirewall.md)

Gets RocketCyber firewalls from an account

### [Get-RocketCyberIncident](site/Incidents/Get-RocketCyberIncident.md)

Gets incident information from the RocketCyber API

### [Get-RocketCyberModuleSettings](site/Internal/Get-RocketCyberModuleSettings.md)

Gets the saved RocketCyber configuration settings

### [Get-RocketCyberOffice](site/Office/Get-RocketCyberOffice.md)

Gets office information from the RocketCyber API

### [Get-RocketCyberReport](site/Reports/Get-RocketCyberReport.md)

Gets a report export from the RocketCyber API

### [Get-RocketCyberSuppressionRule](site/Suppression/Get-RocketCyberSuppressionRule.md)

Gets suppression rules from the RocketCyber API

### [Get-RocketCyberUriParameter](site/Internal/Get-RocketCyberUriParameter.md)

Gets the query string parameters from a public function

### [Import-RocketCyberModuleSettings](site/Internal/Import-RocketCyberModuleSettings.md)

Imports the RocketCyber BaseURI & API key information to the current session

### [Invoke-RocketCyberRequest](site/Internal/Invoke-RocketCyberRequest.md)

Makes an API request to the RocketCyber API

### [Remove-RocketCyberAPIKey](site/Internal/Remove-RocketCyberAPIKey.md)

Removes the RocketCyber API key from the global variable

### [Remove-RocketCyberBaseURI](site/Internal/Remove-RocketCyberBaseURI.md)

Removes the RocketCyber base URI global variable

### [Remove-RocketCyberModuleSettings](site/Internal/Remove-RocketCyberModuleSettings.md)

Removes the stored RocketCyber configuration folder

### [Test-RocketCyberAPIKey](site/Internal/Test-RocketCyberAPIKey.md)

Test the RocketCyber API key
