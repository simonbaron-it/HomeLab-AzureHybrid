# Automation
> This documentation covers the automation of Azure infrastructure administration and hybrid environment health checks using Azure PowerShell and Bicep.
>
> The implementation focuses on resource inventory, virtual machine lifecycle management, consolidated infrastructure reporting, repeatable Azure resource deployment, operational validation and cost management.

## Scenario and Objectives

### Business Scenario
A simulated organisation operates Windows Server 2025 infrastructure across an on-premises Hyper-V lab and Microsoft Azure. Previous phases introduced hybrid identity synchronisation, Azure Arc management, Azure Monitor, Azure File Sync, and Azure VM patching and recovery.

As the infrastructure environment expands, the IT team requires repeatable methods of managing cloud resources, reporting on infrastructure health and deploying consistent configurations. The objective is to reduce reliance on manual Azure portal administration by introducing PowerShell automation and Infrastructure as Code (IaC), while retaining the existing operational and security controls.

### Objectives
- Configure Azure PowerShell and verify authenticated access to the existing Azure subscription and resources.
- Develop a script to inventory Azure resources and export their configuration to CSV.
- Automate controlled start, status and deallocation operations for the Azure VM `AZ-LAB01`.
- Extend the existing on-premises infrastructure health reporting with Azure resource and hybrid management checks.
- Combine on-premises and Azure results into a consolidated infrastructure health report.
- Create modular Bicep templates for repeatable deployment of an isolated Azure network, with an optional Windows Server VM deployment.
- Validate script behaviour, Bicep deployments, resource isolation, security and cleanup.

## Scope
Phase 7 introduces automation for resources already deployed in the hybrid infrastructure lab. Azure PowerShell is used to query and administer selected resources in `rg-hybridlab-swc-01`, while the existing on-premises `InfrastructureHealthCheck.ps1` script is retained and supplemented with separate Azure checks.

Bicep deployment exercises are isolated in the temporary resource group `rg-hybridlab-iac-01`, using a separate `10.40.0.0/16` virtual network. This allows deployment, parameterisation, validation and cleanup without modifying the existing Azure workload network or services established in Phases 1–6.

> Phase 7 does not introduce a site-to-site VPN, change the existing Active Directory or Cloud Sync configuration, alter `FS01` file synchronisation endpoints, or reconfigure the Azure Backup policy. Bicep deployment of a second Azure VM is a controlled exercise subject to VM availability and cost.
>
>The automation scripts distinguish resource existence and Azure control-plane status from end-to-end service health. Existing monitoring, synchronisation and backup tests remain the authoritative operational checks for those services.

## Phase 7 Infrastructure

|Component|Configuration|
|---|---|
|On-Premises Management Server|`MGMT01` — `10.10.10.30`|
|On-Premises File Server|`FS01` — `10.10.10.20`|
|Existing AD Domain|`baron.example.com`|
|Azure Region|`Sweden Central`|
|Existing Resource Group|`rg-hybridlab-swc-01`|
|Existing Azure VM|`AZ-LAB01` — `Standard_B2s_v2`|
|Existing Virtual Network|`vnet-hybridlab-swc-01` — `10.30.0.0/16`|
|Azure Arc Targets|`MGMT01`, `FS01`|
|Log Analytics Workspace|`law-hybridlab-swc-01`|
|Azure Storage Account|`sthybridfileswc01`|
|Recovery Services Vault|`rsv-hybridlab-swc-01`|
|Automation Tools|`PowerShell 7`, `Az PowerShell modules`, `VS Code`, `Bicep CLI`|
|Existing On-Premises Script|`InfrastructureHealthCheck.ps1`|
|Phase 7 Automation Scripts|`Get-AzureInventory.ps1`, `Set-LabVmState.ps1`, `Get-HybridHealth.ps1`, `Merge-HealthReports.ps1`|
|Local Reporting Directory|`C:\LabAutomation\Output`|
|Bicep Test Resource Group|`rg-hybridlab-iac-01`|
|Bicep Test Network|`vnet-iaclab-01` — `10.40.0.0/16`|
|Bicep Test Subnet|`snet-iaclab-workloads-01` — `10.40.1.0/24`|
|Bicep Test NSG|`nsg-iaclab-01`|
|Test VM|`AZ-IAC01`|
|Existing Cost Budget|£20 monthly; alerts at 50%, 80% and 100%|

## Automation Architecture
Phase 7 uses two complementary automation approaches. Azure PowerShell retrieves current Azure configuration and performs controlled operational actions, while Bicep defines Azure resources declaratively for repeatable deployment. The original on-premises health-check script continues to assess Windows Server, Active Directory, DNS, DHCP and file-service functions. A separate Azure health-check script uses the Azure management plane and selected local checks, with both reports combined into a shared CSV format.

The Bicep test environment remains separate from the established hybrid lab. No connectivity between the test network and the existing on-premises or Azure networks is required for the network deployment exercise.

<i>Insert Architeture Diagram</i>

> **Deployment Decision:** Azure resource administration and reporting were separated from the existing on-premises health-check implementation. This preserves the established checks and avoids introducing Azure dependencies into the original script. Infrastructure as Code exercises are deployed into a dedicated temporary resource group to protect the resources configured during Phases 1–6.

## Azure PowerShell Preparation

### Tooling and Authentication
PowerShell 7 and the required Az PowerShell modules were prepared for Azure resource administration. Windows PowerShell 5.1 was retained for compatibility with the existing on-premises script and its Windows Server administration modules.

|Tool|Configuration|
|---|---|
|PowerShell 7 Version|`version tested`|
|Az PowerShell Modules|`module versions or installation confirmation`|
|Az.ConnectedMachine|`cmdlet/module verification`|
|Visual Studio Code|`installation or version`|
|Bicep CLI|`version`|
|Authentication Method|`Interactive Microsoft Entra sign-in with MFA`|
|Azure Subscription Context|`subscription name`|

The active Azure context and access to the existing resource group were verified before executing any automation. Resource discovery was initially performed through read-only PowerShell commands.

```powershell
Connect-AzAccount
Get-AzSubscription | Select-Object Name, Id, State
Set-AzContext -SubscriptionId '<SUBSCRIPTION-ID>'

Get-AzContext
Get-AzResourceGroup -Name 'rg-hybridlab-swc-01'
Get-AzVM -ResourceGroupName 'rg-hybridlab-swc-01' -Name 'AZ-LAB01' -Status
```

<i>Screenshot?</i>

## Azure Resource Inventory Automation

### Inventory Script
**[Get-AzureInventory.ps1](.\Scripts\Get-AzureInventory.ps1)** queries Azure resources within the existing resource group and exports selected configuration fields to a timestamped CSV. The script uses the active Azure PowerShell session and does not require credentials to be stored in its source code.

|Setting|Configuration|
|---|---|
|Script|`Scripts/Get-AzureInventory.ps1`|
|Query Scope|`rg-hybridlab-swc-01`|
|Primary Cmdlet|`Get-AzResource`|
|Recorded Fields|Resource name, resource type, resource group, region, tags and subscription reference|
|Output Format|CSV|
|Output Directory||
|Azure Changes|None — read-only inventory|

### Inventory Validation
The exported inventory was compared with the resource group contents in the Azure portal to verify the script's scope and accuracy. A second execution was used to confirm that the report could be generated repeatedly with a new timestamp.

<i>Screenshot?</i>

## Azure VM Lifecycle Automation

### VM Management Script
**[Set-LabVmState.ps1](.\Scripts\Set-LabVmState.ps1)** provides controlled status, start and deallocation operations for `AZ-LAB01`. The script accepts an explicit action, checks the VM's existing state and uses PowerShell's `SupportsShouldProcess` functionality to support confirmation and `-WhatIf` previews before performing a change.

```powershell
.\Scripts\Set-LabVmState.ps1 -Action Status
.\Scripts\Set-LabVmState.ps1 -Action Start -WhatIf
.\Scripts\Set-LabVmState.ps1 -Action Start
.\Scripts\Set-LabVmState.ps1 -Action Deallocate -WhatIf
.\Scripts\Set-LabVmState.ps1 -Action Deallocate
```

### Lifecycle Validation
<i>Screenshot?</i>

## Hybrid Infrastructure Health Checks

### Existing On-Premises Health Reporting
The existing `InfrastructureHealthCheck.ps1` script from the on-premises infrastructure project was retained. It provides checks for server connectivity, Windows services, DNS, Active Directory replication, DHCP failover, SMB access and disk capacity.

It generates an `InfrastructureHealth-*.csv` file using the following fields: `Time`, `Category`, `Target`, `Check`, `Status` and `Detail`.

### Azure Health Reporting
**[Get-HybridHealth.ps1](.\Scripts\Get-HybridHealth.ps1)** extends the reporting model with selected Azure control-plane and local service checks. Its output follows the same CSV column structure, enabling the reports to be merged without altering the existing on-premises script.

|Check|Source|Meaning|
|---|---|---|
|`AZ-LAB01` Power State|Azure Compute|Reports VM running, deallocated or another state|
|`MGMT01`, `FS01` Arc Status|Azure Arc|Reports the Azure-side connection state|
|Log Analytics Workspace|Azure Resource Manager|Confirms the workspace resource exists|
|Storage Account|Azure Resource Manager|Confirms the storage account resource exists|
|Recovery Services Vault|Azure Resource Manager|Confirms the backup vault resource exists|
|Selected `MGMT01` Services|Local Windows service checks|Reports the relevant local service states|
|`\\FS01\CompanyData` Access|Local network/SMB check|Confirms access for the current user context|

> A successful workspace, storage account or vault existence check is not equivalent to successful telemetry ingestion, File Sync health or completed backup jobs. Those functions were assessed independently during Phases 4–6.

<i>Screenshot?</i>

### Consolidated Reporting
The original on-premises health check and the new Azure health check produce separate CSV exports. **[Merge-HealthReports.ps1](.\Scripts\Merge-HealthReports.ps1) locates the latest report from each source and combines their contents into a consolidated infrastructure report.

|Report|Filename Pattern|
|---|---|
|On-Premises|`InfrastructureHealth-*.csv`|
|Azure / Hybrid|`AzureHealth-*.csv`|
|Consolidated|`HybridHealthCombined-*.csv`|

#### Report Validation
<i>Screenshot?</i>

## Infrastructure as Code with Bicep

### Template Structure
Bicep was used to define a reusable Azure network deployment in source-controlled files, separating configuration parameters from infrastructure resource definitions. A standalone VM template was also prepared to demonstrate parameterised compute provisioning without modifying `AZ-LAB01`.

```
Bicep/
├── main.bicep
├── main.bicepparam
├── vm.bicep
└── modules/
    └── network.bicep
```

|File|Purpose|
|---|---|
|`main.bicep`|Entry-point template defining inputs, tags, network module and outputs|
|`main.bicepparam`|Deployment parameters for region, naming and network prefixes|
|`modules/network.bicep`|Reusable VNet, workload subnet and NSG definitions|
|`vm.bicep`|Optional Windows Server VM and private network interface deployment|

### Isolated Network Deployment
The first Bicep exercise targets the temporary resource group `rg-hybridlab-iac-01`, rather than the existing `rg-hybridlab-swc-01` lab resource group.

|Component|Test Deployment Configuration|
|---|---|
|Resource Group|`rg-hybridlab-iac-01`|
|Region|`Sweden Central`|
|Virtual Network|`vnet-iaclab-01`|
|Address Space|`10.40.0.0/16`|
|Workload Subnet|`snet-iaclab-workloads-01`|
|Subnet Prefix|`10.40.1.0/24`|
|Network Security Group|`nsg-iaclab-01`|
|Public RDP Exposure|No custom inbound RDP allow rule|

> The templates were checked with the Bicep linter and compiler before deployment. Azure Resource Manager `What-If` was then used to preview proposed changes and confirm that they were limited to the disposable resource group.

```powershell
bicep lint '.\Bicep\main.bicep'
bicep build '.\Bicep\main.bicep'

New-AzResourceGroupDeployment `
    -ResourceGroupName 'rg-hybridlab-iac-test-01' `
    -TemplateParameterFile '.\Bicep\main.bicepparam' `
    -WhatIf
```

Following review of the preview, the same template can be deployed without `-WhatIf`.

**Network deployment result:**

<i>Screenshot?</i>

### Repeatability and Parameterisation
A repeat `What-If` run is used to assess whether the deployed network matches the declared configuration. The template's prefix parameter can also be changed temporarily to demonstrate how resource names and the proposed deployment change in response to parameter values.

> The revised prefix is used for preview purposes only before restoring the original parameter; it is not necessary to deploy a second duplicate VNet.

<i>Repeat Deployment Preview Screenshot?</i>

### VM Template
A separate `vm.bicep` template defines a Windows Server 2025 test VM, `AZ-IAC01`, using the isolated test network. It includes a private network interface, a managed OS disk, a configurable VM size and a secure administrator password parameter.

The template is validated through `bicep lint`, `bicep build` and a `What-If` preview. The VM is only deployed if the selected size is available within subscription limits and the estimated additional cost is acceptable.

> Administrator credentials are supplied at deployment time and are not stored in source code or GitHub. No public IP or direct inbound RDP rule is introduced by the VM template.
> 
<i>Screenshot?</i>

## Validation Summary
The Phase 7 validation exercises assess script output, safe Azure administration, reporting consistency and the repeatability of the Bicep deployment.

|Validation|Result|
|---|---|
|PowerShell Tooling and Azure Authentication||
|Read-Only Azure Resource Inventory||
|Timestamped Inventory CSV Export||
|VM State Reporting and What-If||
|Controlled VM Start and Deallocation||
|Azure Arc / Resource Status Reporting||
|On-Premises and Azure Report Consolidation||
|Bicep Lint and Build||
|Network Deployment Preview||
|Temporary VNet, Subnet and NSG Deployment||
|Repeatability and Parameterisation||
|Optional VM Template Validation||
|Temporary Resource Cleanup||
|Existing Hybrid Services Unaffected||

## Security and Operational Considerations

### Automation Security
The automation work is intended to improve repeatability and operational visibility while preserving the existing Azure and Windows Server security model.

Key considerations included:
- Authenticating to Azure through the existing Microsoft Entra identity and MFA, without embedding credentials in scripts.
- Verifying the active Azure subscription and resource group before running administrative commands.
- Restricting Azure permissions to those needed for inventory, VM management and temporary Bicep deployments.
- Using PowerShell confirmation and `-WhatIf` before state-changing VM actions.
- Using Bicep `What-If` and a dedicated test resource group to avoid unintended changes to existing infrastructure.
- Handling VM administrator passwords as secure parameters, without committing secrets or authentication data to GitHub.
- Preserving the original on-premises health-check script, Cloud Sync services, Azure Arc integrations, File Sync configuration and backup policies.
- Avoiding public inbound RDP exposure for test workloads.
- Reviewing and redacting generated reports and screenshots before publication.

### Cost Management
The existing £20 monthly Azure budget and notifications at 50%, 80% and 100% remain the reference point for Phase 7. The PowerShell reporting exercises primarily query existing resources and are designed to avoid unnecessary VM runtime. Temporary Bicep networking resources are deployed separately and removed after validation.

### Cleanup Result?

## Phase 7 Summary

- Azure Administration: 
- VM Lifecycle Management: 
- Hybrid Health Reporting: 
- Infrastructure as Code: 
- Security and Cost:
