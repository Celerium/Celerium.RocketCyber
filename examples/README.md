<h1 align="center">
  <br>
  <a href="http://Celerium.org"><img src="https://raw.githubusercontent.com/Celerium/Celerium.RocketCyber/refs/heads/main/.github/images/Celerium_PoSHGallery_Celerium.RocketCyber.png" alt="_CeleriumDemo" width="200"></a>
  <br>
  Celerium.RocketCyber_Examples
  <br>
</h1>

---

## Examples

- :book: Project documentation can be found on [Github Pages](https://celerium.github.io/Celerium.RocketCyber/)
- :book: RocketCyber's REST API documentation can be found in the [RocketCyber Customer API guide](https://api-doc.rocketcyber.com/)

Every example only uses read-only (GET) requests and needs version 2.0.0 or later of the module.

|Script                                                                  |Description                                                                                 |
|------------------------------------------------------------------------|--------------------------------------------------------------------------------------------|
|[Invoke-AccountSummaryExample.ps1](Invoke-AccountSummaryExample.ps1)    |Returns the agent, firewall, open incident, & active suppression rule counts of an account  |
|[Get-RocketCyberAgentsReport](Get-RocketCyberAgentsReport)              |Creates a CSV & HTML report of the agents of an account                                     |
|[Get-RocketCyberCustomersReport](Get-RocketCyberCustomersReport)        |Creates a CSV & HTML report of the customers of an account with their agent & firewall count|
|[Get-RocketCyberIncidentsReport](Get-RocketCyberIncidentsReport)        |Creates a CSV & HTML report of the incidents of an account                                  |

```posh
# The base uri & API key can also come from Export-RocketCyberModuleSettings or the ROCKETCYBER_* environment variables
.\Invoke-AccountSummaryExample.ps1 -ApiKey (Read-Host -AsSecureString) -Verbose

.\Get-RocketCyberAgentsReport\Get-RocketCyberAgentsReport.ps1 -ApiKey '12345' -AccountId 12345 -Report All -ShowReport
```

- Help info and a list of parameters can be found by running `Get-Help <script path>`, such as:

```posh
Get-Help .\Get-RocketCyberCustomersReport\Get-RocketCyberCustomersReport.ps1 -Full
```

:warning: Please note that the following examples are provided **"AS IS"** and only serve as a proof of concept to show possible uses of the [Celerium.RocketCyber](https://github.com/Celerium/Celerium.RocketCyber) PowerShell wrapper

---

## Buy me a coffee

Whether you use this project, have learned something from it, or just like it, please consider supporting it by buying me a coffee, so I can dedicate more time on open-source projects like this :)

<a href="https://www.buymeacoffee.com/Celerium" target="_blank"><img src="https://www.buymeacoffee.com/assets/img/guidelines/download-assets-sm-2.svg" alt="Buy Me A Coffee" style="width:150px;height:50px;"></a>

---

## Agent Reports

![Agent Reports](https://raw.githubusercontent.com/Celerium/Celerium.RocketCyber/main/.github/images/Celerium_RocketCyberAgentsReport.png)

## Customer Reports

![Customer Reports](https://raw.githubusercontent.com/Celerium/Celerium.RocketCyber/main/.github/images/Celerium_RocketCyberCustomersReport.png)

## Incident Reports

![Incident Reports](https://raw.githubusercontent.com/Celerium/Celerium.RocketCyber/main/.github/images/Celerium_RocketCyberIncidentsReport.png)
