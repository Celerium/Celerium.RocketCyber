---
document type: cmdlet
external help file: Celerium.RocketCyber-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.RocketCyber/site/Internal/Export-RocketCyberModuleSettings.html
Locale: en-US
Module Name: Celerium.RocketCyber
parent: PUT
PlatyPS schema version: 2024-05-01
title: Export-RocketCyberModuleSettings
---

# Export-RocketCyberModuleSettings

## SYNOPSIS

Exports the RocketCyber BaseURI & API key information to file

## SYNTAX

### Set (Default)

```
Export-RocketCyberModuleSettings [[-RocketCyberConfigPath] <string>]
 [[-RocketCyberConfigFile] <string>] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Export-RCModuleSettings

## DESCRIPTION

The Export-RocketCyberModuleSettings cmdlet exports the RocketCyber BaseURI & API key information to file

Making use of PowerShell's System.Security.SecureString type, exporting module settings encrypts your API key in a format
that can only be unencrypted with the your Windows account as this encryption is tied to your user principal
This means that you cannot copy your configuration file to another computer or user account and expect it to work

On Linux & macOS the SecureString is NOT encrypted, it is recommended to use the ROCKETCYBER_BASE_URI
& ROCKETCYBER_API_KEY environment variables or a secret store instead

## EXAMPLES

### EXAMPLE 1

```powershell
Export-RocketCyberModuleSettings
```

Validates that the BaseURI & API key are set then exports their values
to the current user's RocketCyber configuration file located at:
    $env:USERPROFILE\Celerium.RocketCyber\config.psd1

### EXAMPLE 2

```powershell
Export-RocketCyberModuleSettings -RocketCyberConfigPath C:\Celerium.RocketCyber -RocketCyberConfigFile MyConfig.psd1
```

Validates that the BaseURI & API key are set then exports their values
to the current user's RocketCyber configuration file located at:
    C:\Celerium.RocketCyber\MyConfig.psd1

## PARAMETERS

### -RocketCyberConfigFile

Define the name of the RocketCyber configuration file

By default the configuration file is named:
    config.psd1

```yaml
Type: System.String
DefaultValue: config.psd1
SupportsWildcards: false
Aliases:
- RocketCyberConfFile
ParameterSets:
- Name: (All)
  Position: 1
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -RocketCyberConfigPath

Define the location to store the RocketCyber configuration file

By default the configuration file is stored in the following location:
    $env:USERPROFILE\Celerium.RocketCyber

```yaml
Type: System.String
DefaultValue: $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.RocketCyber"}else{".Celerium.RocketCyber"}) )
SupportsWildcards: false
Aliases:
- RocketCyberConfPath
ParameterSets:
- Name: (All)
  Position: 0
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

## OUTPUTS

## NOTES

N/A


## RELATED LINKS

- [](https://celerium.github.io/Celerium.RocketCyber/site/Internal/Export-RocketCyberModuleSettings.html)
