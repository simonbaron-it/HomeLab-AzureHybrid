# Final Architecture Overview
This project extended my existing Windows Server 2025 homelab into Microsoft Azure. Across seven implementation phases, it demonstrated hybrid identity, cloud-based server management, monitoring, file synchronisation, VM maintenance and recovery, and infrastructure automation.

The design integrates on-premises services with Azure without a site-to-site VPN or migration of the existing Active Directory environment. Cloud-facing agents use outbound HTTPS connections, while the Azure-hosted VM remains on a separate virtual network.

## Master Architecture Diagram

<img src="../Images/Final%20Azure%20Infrastructure%20Diagram.png" width="1000"/>

### Architecture Components

| Layer | Components | Purpose |
|---|---|---|
| On-premises foundation | `DC01`, `DC02`, `RTR01`, `FS01`, `MGMT01`, `CLIENT01`; Active Directory domain `baron.example.com` | Existing identity, routing, file services, administration and client environment |
| Azure foundation | `rg-hybridlab-swc-01`, VNet, workload subnet, NSG, `AZ-LAB01`, managed disks, Azure Bastion Developer | Isolated Azure-hosted Windows Server 2025 workload with private administration |
| Identity and management | Microsoft Entra ID, Entra Cloud Sync, Azure Arc-enabled Servers | Synchronise a pilot set of AD identities and manage `MGMT01` and `FS01` from Azure |
| Monitoring and storage | Azure Monitor Agent, Data Collection Rules, Log Analytics, alerting; Azure Files and Azure File Sync | Collect selected server telemetry, notify on test alerts and synchronise an isolated file-share pilot |
| Maintenance and recovery | Azure Update Manager, Recovery Services vault, Azure Backup policy | Patch and recover selected files from the Azure VM `AZ-LAB01` |
| Infrastructure automation | Bicep, Azure CLI, GitHub Actions, Microsoft Entra OIDC federation | Validate, preview and test reproducible Azure networking in a separate environment |

## How the Hybrid Environment Connects

- **Identity:** The Cloud Sync agent on `MGMT01` synchronises selected users and groups from the `CloudSync-Pilot` OU to Microsoft Entra ID, including password hash synchronisation.
- **Management:** `MGMT01` and `FS01` connect to Azure Arc over outbound HTTPS. They retain their existing on-premises roles and domain membership.
- **Monitoring:** Azure Monitor Agent sends selected Windows events, performance counters and heartbeats to Log Analytics. `AZ-LAB01` was also monitored during powered-on testing; an alert and email notification were validated.
- **Storage:** Azure File Sync synchronises `FS01`'s dedicated `E:\AzureSync-Test` directory with the Azure Files share `fs01-labdata`, without changing the existing departmental shares.
- **Operations:** Azure Update Manager assesses and installs updates on `AZ-LAB01`; Azure Backup protects that VM, and file-level recovery was verified using `CLIENT01`.
- **Automation:** GitHub Actions automatically lints and builds Bicep on code changes. A manually triggered workflow authenticates using OIDC to run Azure What-If only; it does not deploy resources.

## Key Design Decisions
- **No permanent inbound RDP exposure:** Administration uses Azure Bastion Developer. Temporary public IPs used for outbound maintenance or testing were removed afterwards.
- **No site-to-site VPN:** Hybrid identity, Arc management, monitoring and File Sync rely on outbound service connectivity; the Azure VM is not joined to the on-premises AD domain.
- **Controlled pilot scope:** Identity sync is restricted to pilot accounts, File Sync to a test folder, and recovery testing to synthetic Azure VM data. Azure File Sync is not treated as a backup solution.
- **Cost-aware implementation:** Resources are tagged and monitored against an Azure budget; the VM is normally deallocated outside lab sessions, and isolated test resources were removed after validation.

## Supporting Documentation
The [root README](../README.md) provides the seven-phase implementation roadmap and links to the detailed technical guides. Each phase contains configuration decisions, validation results and supporting evidence; the [Bicep source](../iac/) and [GitHub Actions workflow](../.github/workflows/bicep-ci.yml) document the automation implementation.



