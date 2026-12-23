---
document type: cmdlet
external help file: Celerium.RocketCyber-Help.xml
grand_parent: Defender
HelpUri: https://celerium.github.io/Celerium.RocketCyber/site/Defender/Get-RocketCyberDefender.html
Locale: en-US
Module Name: Celerium.RocketCyber
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-RocketCyberDefender
---

# Get-RocketCyberDefender

## SYNOPSIS

Gets defender information from the RocketCyber API

## SYNTAX

### Index (Default)

```
Get-RocketCyberDefender [[-AccountId] <long>] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Get-RCDefender

## DESCRIPTION

The Get-RocketCyberDefender cmdlet gets an accounts defender information
from the RocketCyber API

This includes various health & risk values

The Get-RocketCyberDefender cmdlet invokes the GET method of the /v3/defender endpoint

## EXAMPLES

### EXAMPLE 1

```powershell
Get-RocketCyberDefender
```

Gets defender information from all accounts accessible
by the API key

### EXAMPLE 2

```powershell
Get-RocketCyberDefender -AccountId 12345
```

Gets defender information from account 12345

## PARAMETERS

### -AccountId

The account ID to pull data for

If not provided, data will be pulled for all accounts
accessible by the API key

```yaml
Type: System.Int64
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: false
  ValueFromPipeline: true
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### System.Int64

{{ Fill in the Description }}

## OUTPUTS

## NOTES

Endpoint : GET /v3/defender


## RELATED LINKS

- [](https://celerium.github.io/Celerium.RocketCyber/site/Defender/Get-RocketCyberDefender.html)
