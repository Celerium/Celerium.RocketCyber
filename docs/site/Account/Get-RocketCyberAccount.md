---
document type: cmdlet
external help file: Celerium.RocketCyber-Help.xml
grand_parent: Account
HelpUri: https://celerium.github.io/Celerium.RocketCyber/site/Account/Get-RocketCyberAccount.html
Locale: en-US
Module Name: Celerium.RocketCyber
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-RocketCyberAccount
---

# Get-RocketCyberAccount

## SYNOPSIS

Gets account information from the RocketCyber API

## SYNTAX

### Index (Default)

```
Get-RocketCyberAccount [[-AccountId] <long>] [-Details] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Get-RCAccount

## DESCRIPTION

The Get-RocketCyberAccount cmdlet gets account information for all
accounts or for a given account ID from the RocketCyber API

The Get-RocketCyberAccount cmdlet invokes the GET method of the /v3/account endpoint

## EXAMPLES

### EXAMPLE 1

```powershell
Get-RocketCyberAccount
```

Account data will be retrieved from all accounts accessible
by the API key

### EXAMPLE 2

```powershell
Get-RocketCyberAccount -AccountId 12345
```

Account data will be retrieved for the account with the AccountId 12345

### EXAMPLE 3

```powershell
12345 | Get-RocketCyberAccount -Details
```

Account data, including the details of each sub-account, will be retrieved
for the account with the AccountId 12345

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

### -Details

Should additional details for each sub-account be displayed
in the return data

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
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

Endpoint : GET /v3/account


## RELATED LINKS

- [](https://celerium.github.io/Celerium.RocketCyber/site/Account/Get-RocketCyberAccount.html)
