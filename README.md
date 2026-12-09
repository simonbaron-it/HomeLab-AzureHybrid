# Hybrid Azure Infrastructure Lab

`Azure Administration` · `Windows Server` · `Hybrid Active Directory/Entra ID` · `Azure Arc` · `Azure Monitor` · `Azure Files` · `Patching & Backup` · `PowerShell` · `Bicep` · `Infrastructure Troubleshooting`

> <b>Extending an existing Windows Server 2025 lab into Microsoft Azure</b>   
> A hands-on infrastructure engineering project focused on hybrid identity, Azure administration, server management, monitoring, storage, recovery, and automation.

## Project Overview
This project extends my completed [Windows Server 2025 Enterprise-Style Infrastructure Lab](https://github.com/simonbaron-it/HomeLab-EnterpriseEnvironment) into Microsoft Azure. The existing environment provides on-premises Active Directory, DNS, DHCP, routing, file services, centralised administration, monitoring, and PowerShell automation.

The project introduces Azure infrastructure and hybrid management while retaining the existing on-premises environment. It focuses on practical infrastructure engineering responsibilities, including deployment, administration, identity integration, monitoring, maintenance, automation and troubleshooting.

### Project objectives
- Deploy and securely administer Azure networking and a Windows Server VM.
- Synchronise selected on-premises Active Directory identities to Microsoft Entra ID.
- Manage existing Windows servers using Azure Arc.
- Collect operational logs, query telemetry, and configure alerts with Azure Monitor.
- Extend a test file share from the on-prem file server into Azure using Azure File Sync.
- Test patching, Azure VM backup, and recovery processes.
- Automate Azure deployment using Infrastructure as Code and Bicep.

## Implementation Roadmap

|Phase|Engineering Focus|Status|
|---|---|---|
|01 - Azure Foundation|Resource governance, networking, NSGs, VM deployment and secure administration|![Complete](https://img.shields.io/badge/-Complete-brightgreen)|
|02 - Hybrid Identity|Entra Cloud Sync, pilot users/groups, password synchronisation and identity lifecycle testing|![Complete](https://img.shields.io/badge/-Complete-brightgreen)|
|03 - Hybrid Management|Onboard `FS01` and `MGMT01` to Azure Arc|![Complete](https://img.shields.io/badge/-Complete-brightgreen)|
|04 - Monitoring|Log Analytics, Data Collection Rules, KQL and alert testing|![Complete](https://img.shields.io/badge/-Complete-brightgreen)|
|05 - Hybrid Storage|Azure Files, File Sync and synchronisation diagnostics|![Complete](https://img.shields.io/badge/-Complete-brightgreen)|
|06 - Operations|Azure Update Manager, Azure VM backup and file-level recovery|![Complete](https://img.shields.io/badge/-Complete-brightgreen)|
|07 - Automation|Infrastructure as Code and Deployment Automation|![Complete](https://img.shields.io/badge/-Complete-brightgreen)|

## Final Architecture Diagram
> The completed environment extends an existing Windows Server 2025 infrastructure into Microsoft Azure, integrating hybrid identity, Azure Arc management, centralised monitoring, file synchronisation, patch management, backup and recovery, and Infrastructure as Code automation.

<img src="Images/Final%20Azure%20Infrastructure%20Diagram.png" width="1000"/>

## Technical Documentation
- ### [Final Architecture Overview](Documentation/Final%20Architecture%20Overview.md)
The project is documented across seven implementation phases, with each technical guide covering configuration, deployment decisions, validation and operational considerations. Screenshots and command output provide supporting evidence where relevant.

|Area|Documentation|
|---|---|
|Azure Foundation|[Azure Foundation & Infrastructure Deployment](Documentation/01%20Azure%20Foundation.md)|
|Hybrid Identity|[AD & Entra ID - Entra Cloud Sync](Documentation/02%20Hybrid%20Identity.md)|
|Hybrid Management|[Azure Arc & Hybrid Server Management](Documentation/03%20Hybrid%20Management.md)|
|Azure Monitoring|[Log Analytics Workspace, Data Collection Rules & Alerts](Documentation/04%20Azure%20Monitoring.md)|
|File Services|[Azure Files Share, Azure File Sync Agent & Storage Sync Service](Documentation/05%20Hybrid%20Storage.md)|
|Patching and Recovery|[Azure Update Manager, Recovery Services Vault & Azure Backup](Documentation/06%20Patching%20and%20Recovery.md)|
|Automation|[Infrastructure as Code, Bicep, Azure CLI & GitHub Actions](Documentation/07%20Automation.md)|

## Technical Skills Developed
- <b>Azure Infrastructure Administration:</b> Deploy, configure and secure Azure Virtual Machines, Virtual Networks, Network Security Groups, RBAC and cloud resources.
- <b>Hybrid Identity & Server Management:</b> Integrate on-premises Active Directory with Microsoft Entra ID using Cloud Sync, and manage Windows servers through Azure Arc.
- <b>Azure Monitoring:</b> Implement Azure Monitor, Log Analytics, KQL queries and alerting to monitor infrastructure.
- <b>Hybrid Storage, Backup & Recovery:</b> Configure Azure Files and File Sync, manage server patching through Azure Update Manager, and validate backup and recovery procedures.
- <b>Infrastructure as Code & Automation:</b> Develop modular Bicep templates, deploy and validate Azure infrastructure using Azure CLI, automate template validation with GitHub Actions, and configure secure Microsoft Entra OIDC authentication for deployment previews.
- <b>Infrastructure Security & Governance:</b> Apply least-privilege access, network security controls, resource governance and Azure cost management practices.
