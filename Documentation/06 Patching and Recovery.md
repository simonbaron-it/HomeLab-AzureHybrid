# Patching and Recovery
> This documentation covers the implementation and validation of Windows Server patch management, Azure VM backup and file-level recovery using Azure Update Manager and Azure Backup.
>
> The implementation focuses on update assessment and deployment, backup policy configuration, recovery-point verification, restoration of test data, operational validation and cost management.

## Scenario and Objectives

### Business Scenario
A simulated organisation operates an existing Windows Server 2025 infrastructure across an on-premises Hyper-V lab and Microsoft Azure. Previous phases introduced hybrid identity synchronisation, Azure Arc management, centralised monitoring and Azure File Sync.

As the organisation adopts Azure-hosted workloads, the infrastructure team must be able to assess and deploy operating system updates, protect virtual machines against data loss, and recover files following accidental deletion or modification. The objective is to establish and validate repeatable maintenance and recovery procedures for the Azure-hosted Windows Server without disrupting the existing on-premises services.

### Objectives
- Assess available Windows Server updates using Azure Update Manager.
- Deploy applicable updates to `AZ-LAB01` and verify server health following maintenance.
- Configure an Azure Recovery Services vault and an appropriate Azure VM backup policy.
- Create and verify backup recovery points before and after the maintenance exercise.
- Demonstrate file-level recovery of deleted and modified test files from an earlier recovery point.
- Review backup security, retention, outbound connectivity and ongoing Azure costs.

## Scope
Phase 6 focuses on the existing Azure VM `AZ-LAB01`, deployed in Phase 1 and monitored during Phase 4. It reuses the Azure resource group, VM, workload subnet, NSG, managed disks and budget established in earlier phases. A Recovery Services vault and Azure Backup policy are introduced to protect the VM, while Azure Update Manager is used for guest OS update assessment and installation.

A dedicated directory on the `AZ-LAB01` disk `C:` is used for controlled recovery testing. The recovery exercise targets synthetic data and does not alter the existing on-premises file server or the Azure File Sync pilot directory.
> Azure VM Backup in this phase protects `AZ-LAB01` and its included managed disk. It does not back up the `FS01` server or the Azure Files share created in Phase 5. Azure File Sync provides synchronisation rather than an independent versioned backup.
> 
> `AZ-LAB01` does not retain a permanent public IP. Temporary outbound connectivity may be required for Windows Update and other VM-initiated service operations. No public inbound RDP access is introduced.

## Phase 6 Infrastructure

|Component|Configuration|
|---|---|
|Azure Region|`Sweden Central`|
|Resource Group|`rg-hybridlab-swc-01`|
|Azure VM|`AZ-LAB01` — `10.30.1.4`|
|Operating System|`Windows Server 2025 Datacenter Gen 2`|
|VM Size|`Standard_B2s_v2`|
|Boot Security|`Trusted Launch`, `Secure Boot`, `vTPM`|
|OS Disk|`Standard SSD LRS` — `127 GiB`|
|VM Administration|`Azure Bastion Developer`|
|Update Service|`Azure Update Manager`|
|Backup Service|`Azure Backup`|
|Recovery Services Vault|`rsv-hybridlab-swc-01`|
|Backup Policy|`bp-azlab01-daily-01`|
|Backup Storage Redundancy|`Locally Redundant Storage (LRS)`|
|Recovery Test Directory|`C:\Recovery-Test`|
|File Recovery Host|`CLIENT01`|
|Existing Cost Budget|£20 monthly; alerts at 50%, 80% and 100%|

## Patching and Recovery Architecture
The implementation uses Azure Update Manager to assess and install applicable Windows updates on `AZ-LAB01`. Azure Backup protects the VM using a Recovery Services vault, creating recovery points from which selected files can be retrieved without restoring the full VM.

Test files are created on the VM's disk before the first backup. After maintenance, a second recovery point captures the updated state. An earlier recovery point is then used to retrieve intentionally deleted or modified files and verify their integrity.

<img src="../Images/Phase%206%20Architecture%20Diagram.png" width="1000"/>

> **Deployment Decision:** The existing `AZ-LAB01` VM was selected for controlled patching and recovery testing to avoid disrupting on-premises services. Azure Backup was configured with an Enhanced policy and short retention periods to limit ongoing costs. File-level recovery was performed using the `CLIENT01` VM, allowing individual files to be restored without requiring a full VM recovery.

## Pre-Maintenance Preparation

### Server Health and Update Baseline
Before configuring the backup and patching services, `AZ-LAB01` was checked to establish a baseline of operating system health and disk availability.

```powershell
# Operating system.
Get-ComputerInfo |
    Select-Object CsName, WindowsProductName, WindowsVersion, OsBuildNumber

# Available volumes and free capacity.
Get-Volume |
    Select-Object DriveLetter, FileSystem, HealthStatus, SizeRemaining
```

|Validation|Result|
|---|---|
|VM Power State|`Running`|
|Windows Server Version/OS Build|`Version 2009`, `Build 26100`|
|OS and Data Volumes|`Healthy`, `Free space: 115505999872 bytes`|

### Recovery Test Data Preparation
A dedicated recovery directory was prepared on `AZ-LAB01`'s OS disk `(C:)`. The test files were created before the initial backup so that their original versions could be recovered later.

<img src="../Images/VM%20Recovery%20Test%20Files.png" width="1000"/>

## Azure Backup Configuration

### Recovery Services Vault Deployment
A Recovery Services vault was configured to hold the protected VM's backup data. Its region, replication setting and security configuration were reviewed before enabling backup protection.

|Setting|Configuration|
|---|---|
|Vault Name|`rsv-hybridlab-swc-01`|
|Resource Group|`rg-hybridlab-swc-01`|
|Region|`Sweden Central`|
|Backup Storage Redundancy|`LRS`|
|Soft Delete|`14 days`|
|Immutability|`Not Enabled`|
|Resource Tags|Consistent with Phase 1 tagging convention|

<img src="../Images/Recovery%20Services%20Vault.png" width="1000"/>

### Azure VM Backup Policy
A backup policy was configured for `AZ-LAB01`. The VM uses Trusted Launch, so the selected backup policy and configuration method were reviewed for compatibility.

|Setting|Configuration|
|---|---|
|Policy Name|bp-azlab01-daily-01|
|Protected Workload|`Azure Virtual Machine`|
|Policy Subtype|`Enhanced`|
|Schedule|`Daily`, `2pm UTC`|
|Daily Retention|`7 days`|
|Instant Restore/Snapshot Retention|`1 day`|
|Long-term Retention|`Disabled`|
|Target VM|`AZ-LAB01`|

<img src="../Images/Backup%20Policy.png" width="1000"/>

### Baseline Backup and Recovery Point
Azure VM backup was enabled for `AZ-LAB01`. An on-demand backup was initiated before the patching exercise to preserve the original recovery-test files and the pre-maintenance server state.

<img src="../Images/Initial%20Backup.png" width="1000"/>

## Azure Update Manager

### Connectivity and Update Assessment
`AZ-LAB01` was assessed using Azure Update Manager after the baseline recovery point was confirmed.

A temporary public IP was configured to support outbound connectivity, before being removed at the end of phase 6 to avoid incurring further charges. No public inbound RDP rule was configured, and administration remained through Azure Bastion Developer.

<img src="../Images/Update%20Manager%20Recommended%20Updates.png" width="1000"/>

### Update Deployment
A controlled, one-time update deployment was performed using Azure Update Manager. The maintenance scope was restricted to `AZ-LAB01`. The on-premises Azure Arc-enabled servers were not included.

<img src="../Images/Update%20Manager%20Summary.png" width="1000"/>

## Post-Maintenance Backup
After patching and server health validation, the recovery test data was modified and a second backup completed successfully to record the new state.

```powershell
'Updated configuration: Version 2' |
    Set-Content 'C:\Recovery-Test\Config-Test.txt'

'Created after patch installation' |
    Set-Content 'C:\Recovery-Test\Post-Maintenance.txt'
```

<img src="../Images/Post%20Maintenance.png" width="1000"/>

## File-Level Recovery Validation
### Simulated Data Loss
To test recovery without affecting operational services, two controlled changes were made to the test files after both backup recovery points had been created.

```powershell
Remove-Item 'C:\Recovery-Test\Delete-Me.txt'

'Incorrect configuration: Version 3' |
    Set-Content 'C:\Recovery-Test\Config-Test.txt'
```

<img src="../Images/Data%20Loss%20Simulation.png" width="1000"/>

### Recovery Point Mount and File Retrieval
The baseline recovery point was selected in the Azure VM Backup File Recovery workflow. The temporary recovery executable was downloaded and run on the `CLIENT01` Hyper-V VM. The mounted backup volume was then inspected for the original test files.

<img src="../Images/Recovered%20Data.png" width="1000"/>

> The file recovery executable and its temporary access password were not committed to the public repository. The mounted volume was unmounted after the recovery test.
>
> Files were recovered to `CLIENT01` and copied to its `(C:)` drive, rather than restored in place to the live `AZ-LAB01` volume.

## Validation Summary

|Test|Action|
|---|---|
|Server Baseline|Checked OS health and disk availability|
|Backup Policy|Configured vault and VM backup policy|
|Baseline Backup|Ran backup before maintenance; confirmed recovery point|
|Update Assessment|Assessed `AZ-LAB01` with Azure Update Manager|
|Patch Deployment|Installed applicable updates|
|Second Recovery Point|Backed up updated test files|
|Simulated Data Loss|Deleted and overwrote selected test files|
|File-Level Recovery|Retrieved files from baseline recovery point|
|Security and Cleanup|Unmounted disks; removed temporary IP; reviewed backup retention|

## Security and Operational Considerations

### Patching and Backup Security
The implementation was designed to support operational maintenance and recovery without exposing additional public management services or disrupting the existing hybrid infrastructure.

Key considerations included:
- Restricting Azure Update Manager deployment to the Azure test VM rather than automatically patching `MGMT01`, `FS01` or the domain controllers.
- Retaining Azure Bastion Developer for VM administration without creating a public inbound RDP rule.
- Removing any temporary public IP after maintenance or recovery operations.
- Using a dedicated test directory on the Azure VM OS disk rather than modifying production-style file services.
- Reviewing vault soft-delete, retention and immutability settings before enabling protection or cleanup.
- Unmounting temporary recovery volumes at the end of the test.
- Distinguishing Azure VM Backup from Azure File Sync and the separate backup requirements for `FS01` or Azure Files.

### Cost Management
The Phase 1 monthly budget of £20, with alerts at 50%, 80% and 100%, remained the reference point for the Phase 6 deployment. Additional costs were reviewed for protected VM backup, recovery-point storage, snapshot retention, and any additional VM runtime during patching and recovery testing.

## Phase 6 Summary
Phase 6 focused on Windows Server maintenance, Azure VM protection and disaster recovery using Azure Update Manager and Azure Backup. The implementation provided practical experience in assessing operating system updates, configuring backup policies, managing recovery points and performing controlled file-level recovery.
- **Windows Server Maintenance:** Used Azure Update Manager to assess available Windows Server updates on `AZ-LAB01` and perform a controlled patch deployment, with post-maintenance health and update status reviewed.
- **Azure Backup:** Deployed a Recovery Services vault with an Enhanced backup policy to protect `AZ-LAB01`, configuring daily backups, recovery-point retention and locally redundant backup storage.
- **Recovery Point Validation:** Created recovery points before and after the maintenance exercise to preserve baseline and modified test data for recovery testing.
- **File-Level Recovery:** Tested file-level recovery using an Azure VM backup recovery point, mounting the recovered volumes on `CLIENT01` to access the original test data without restoring the entire VM.
- **Security and Cost:** Retained Azure Bastion Developer for secure administration, restricted patching to the Azure VM, reviewed backup retention and storage costs, and removed temporary resources where no longer required.

## Next Steps
**Phase 7: Automation** will focus on Azure PowerShell, Bicep and hybrid infrastructure health checks to automate common administrative operations and support repeatable cloud deployments.

The patching and backup processes established in Phase 6 will provide opportunities to evaluate future automation of VM maintenance reporting, backup health checks and recovery-point inventory.
