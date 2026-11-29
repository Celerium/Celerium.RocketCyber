---
title: Tracking CSV
parent: Home
nav_order: 2
---

# Tracking CSV

When updating the documentation for this project, the tracking CSV plays a huge part in organizing of the markdown documents. Any new functions or endpoints should be added to the tracking CSV when publishing an updated module or documentation version

{: .warning }
I recommend downloading the CSV from the link provided rather then viewing the table below

[Tracking CSV](https://github.com/Celerium/Celerium.RocketCyber/blob/main/docs/endpoints.csv)

---

## CSV markdown table

|Category|EndpointUri|Method|Function|Example|Complete|Notes|
|--------|-----------|------|--------|-------|--------|-----|
|Internal||GET|ConvertTo-RocketCyberQueryString|N/A|Yes||
|Internal||GET|Get-RocketCyberUriParameter|N/A|Yes||
|Internal||GET|Invoke-RocketCyberRequest|N/A|Yes||
|Internal||PUT|Add-RocketCyberAPIKey|N/A|Yes||
|Internal||GET|Get-RocketCyberAPIKey|N/A|Yes||
|Internal||DELETE|Remove-RocketCyberAPIKey|N/A|Yes||
|Internal||GET|Test-RocketCyberAPIKey|N/A|Yes||
|Internal||PUT|Add-RocketCyberBaseURI|N/A|Yes||
|Internal||GET|Get-RocketCyberBaseURI|N/A|Yes||
|Internal||DELETE|Remove-RocketCyberBaseURI|N/A|Yes||
|Internal||PUT|Export-RocketCyberModuleSettings|N/A|Yes||
|Internal||GET|Get-RocketCyberModuleSettings|N/A|Yes||
|Internal||GET|Import-RocketCyberModuleSettings|N/A|Yes||
|Internal||DELETE|Remove-RocketCyberModuleSettings|N/A|Yes||
|Account|/v3/account|GET|Get-RocketCyberAccount|Invoke-AccountSummaryExample|Yes|Query: accountId details|
|Agents|/v3/agents|GET|Get-RocketCyberAgent|Get-RocketCyberAgentsReport|Yes|Paged; Query: accountId id hostname ip created os version connectivity config page pageSize sort|
|Apps|/v3/apps|GET|Get-RocketCyberApp||Yes|Query: accountId status sort order|
|Defender|/v3/defender|GET|Get-RocketCyberDefender||Yes|Query: accountId|
|Events|/v3/events|GET|Get-RocketCyberEvent||Yes|Parameter set IndexByEvent; Paged; Query: appId verdict accountId userId deviceId details dates config page pageSize sort|
|Events|/v3/events/summary|GET|Get-RocketCyberEvent||Yes|Parameter set IndexByEventSummary; Query: accountId|
|Firewalls|/v3/firewalls|GET|Get-RocketCyberFirewall|Get-RocketCyberCustomersReport|Yes|Paged; Query: accountId deviceId ipAddress macAddress type counters config page pageSize sort|
|Incidents|/v3/incidents|GET|Get-RocketCyberIncident|Get-RocketCyberIncidentsReport|Yes|Paged; Query: id title accountId description remediation resolvedAt createdAt publishedAt status config page pageSize sort order|
|Office|/v3/office|GET|Get-RocketCyberOffice||Yes|Query: accountId|
|Reports|/v3/reportApi|GET|Get-RocketCyberReport||Yes|Query: userId fileType itemType accountId appId id title description remediation createdAt dates ruleName ipAddress deviceId eventId creatorId; userId fileType itemType are required; optional source-key header|
|Suppression|/v3/suppression/rules|GET|Get-RocketCyberSuppressionRule|Invoke-AccountSummaryExample|Yes|Parameter set Index; Paged; Query: accountId userId ruleId ruleName status stopDate updatedAt modifiedBy config page pageSize sort|
|Suppression|/v3/suppression/rule/{ruleId}|GET|Get-RocketCyberSuppressionRule||Yes|Parameter set ById; Query: accountId userId; userId is required|
