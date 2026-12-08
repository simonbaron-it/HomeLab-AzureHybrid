# Automation
> This documentation covers the implementation of Infrastructure as Code (IaC) and Azure deployment automation using Bicep, Azure CLI and GitHub Actions.
>
> The implementation focuses on reusable infrastructure definitions, deployment validation, repeatability, version-controlled change management, secure GitHub-to-Azure authentication and cost-controlled resource cleanup.

## Scenario and Objectives

### Business Scenario
A simulated organisation operates Windows Server 2025 infrastructure across an on-premises Hyper-V lab and Microsoft Azure. Previous phases established an Azure workload environment, hybrid identity synchronisation, Azure Arc management, monitoring, file synchronisation, and VM patching and recovery.

As the Azure environment develops, the infrastructure team requires a repeatable method for deploying and modifying cloud infrastructure rather than relying exclusively on manual configuration in the Azure portal. Infrastructure changes should be defined in source control, validated before deployment and reviewed for their potential impact.

The objective of Phase 7 is to introduce Infrastructure as Code and an automated validation workflow while keeping the established hybrid environment operational and avoiding unnecessary Azure expenditure.

### Objectives
- Prepare Azure CLI, Bicep and Visual Studio Code for infrastructure deployment.
- Define Azure networking through reusable Bicep modules and a parameter file.
- Validate Bicep syntax and Azure Resource Manager deployments before making changes.
- Deploy an isolated virtual network, subnet and network security group (NSG) using Azure CLI.
- Demonstrate deployment repeatability and controlled changes through parameterisation.
- Define a Windows Server 2025 virtual machine using Bicep without requiring a second VM deployment.
- Introduce GitHub Actions to automatically validate Bicep templates following repository changes.
- Configure Microsoft Entra workload identity federation for a manually triggered, authenticated Azure deployment preview.
- Validate security, resource isolation and cleanup while preserving existing hybrid services.

## Scope
Phase 7 introduces declarative deployment automation to the Azure infrastructure established in Phase 1. Bicep defines a temporary network environment, Azure CLI is used for deployment validation and execution, and GitHub Actions provides automated template checks and an authenticated `What-If` preview.

The implementation is deliberately isolated from the existing Azure resources. A dedicated test resource group, `rg-hybridlab-iac-test-01`, is used to deploy a VNet, workload subnet and NSG within `10.40.0.0/16`. The existing `rg-hybridlab-swc-01` resources and `10.30.0.0/16` workload network remain unchanged.

> Phase 7 does not introduce a site-to-site VPN, change the existing Active Directory or Cloud Sync configuration, alter `FS01` file synchronisation endpoints, or reconfigure the Azure Backup policy. Bicep deployment of a second Azure VM is a controlled exercise subject to VM availability and cost.

## Phase 7 Infrastructure

|Component|Configuration|
|---|---|
|Azure Region|`Sweden Central`|
|IaC Test Resource Group|`rg-hybridlab-iac-test-01`|
|IaC Test Virtual Network|`vnet-iaclab-01` — `10.40.0.0/16`|
|IaC Workload Subnet|`snet-iaclab-workloads-01` — `10.40.1.0/24`|
|IaC Network Security Group|`nsg-iaclab-01`|
|Infrastructure as Code|Azure Bicep, modular templates and `.bicepparam`|
|Deployment Tool|`Azure CLI`|
|Development Environment|`Visual Studio Code` with Bicep extension|
|Source Control|Existing `HomeLab-AzureHybrid` GitHub repository|
|CI Workflow|`.github/workflows/bicep-ci.yml`|
|GitHub Environment|`iac-test`|
|Workload Identity|Microsoft Entra application with GitHub OIDC federation|
|VM Definition|`AZ-IAC01` — template validation only|
|Existing Cost Budget|£20 monthly; alerts at 50%, 80% and 100%|

## Automation Architecture
The Phase 7 workflow separates infrastructure definitions, deployment operations and automated validation. Bicep templates and parameter files are stored in GitHub, while reusable modules define Azure network resources. Azure CLI performs local validation, previews resource changes and deploys the temporary infrastructure into a dedicated resource group.

GitHub Actions validates the Bicep files when changes are pushed or submitted through a pull request. A separate, manually triggered workflow uses Microsoft Entra workload identity federation to authenticate to Azure and run `What-If` against the test resource group. The GitHub workflow does not automatically deploy or modify resources.

<img src="../Images/Phase%207%20Architecture%20diagram.png" width="1000"/>

> **Deployment Decision:** The existing Azure network and VM are excluded from Bicep deployment targets. The temporary IaC network uses a separate resource group and non-overlapping IP range, allowing templates to be created, modified and removed without disrupting the established hybrid environment.
>
> **Automation Decision:** GitHub Actions performs credential-free Bicep validation automatically. Azure authentication and change previews are restricted to manual execution using an environment-scoped federated identity rather than a stored client secret.

## Azure CLI and Bicep Preparation

### Tooling and Authentication
Azure CLI, Bicep and Visual Studio Code are used for the IaC implementation. The tools are installed on a Windows management workstation rather than on the existing domain controllers or Cloud Sync host.

|Tool|Configuration|
|---|---|
|Azure CLI|`2.94.1`|
|Bicep CLI|`0.49.2`|
|Visual Studio Code|`1.149.0`|
|Bicep Extension|`ms-azuretools.vscode-bicep`|
|Git|`2.56.1.windows.2`|
|Azure Authentication|Interactive Microsoft Entra sign-in|

The Azure CLI account context is checked before any template validation or deployment to confirm that commands target the intended subscription.

<img src="../Images/Azure%20Subscription%20PowerShell.png" width="1000"/>

## Infrastructure as Code with Bicep

### Template Structure
The implementation separates the main deployment file, parameter values, network modules and optional compute definition. This avoids defining all infrastructure in a single template and allows individual components to be reused.

|File|Purpose|
|---|---|
|[`main.bicep`](../iac/main.bicep)|Deployment entry point; parameters, resource tags, module calls and outputs|
|[`main.bicepparam`](../iac/main.bicepparam)|Sweden Central deployment parameters and test network addressing|
|[`modules/nsg.bicep`](../iac/modules/nsg.bicep)|Reusable network security group definition and resource ID output|
|[`modules/network.bicep`](../iac/modules/network.bicep)|Reusable VNet, subnet and NSG association|
|[`vm.bicep`](../iac/vm.bicep)|Optional Windows Server 2025 VM definition; not deployed by the main template|
|[`.github/workflows/bicep-ci.yml`](../.github/workflows/bicep-ci.yml)|Automated Bicep validation and manual Azure `What-If`|

### Network Security Group Module
The **[NSG module](../iac/modules/nsg.bicep)** defines `nsg-iaclab-01` and exposes its resource ID to the network module. No custom public inbound RDP rule is included. Azure default NSG rules remain in effect.

### Virtual Network and Subnet Module
The **[network module](../iac/modules/network.bicep)** defines `vnet-iaclab-01` with the `10.40.0.0/16` address space and a workload subnet of `10.40.1.0/24`. The subnet is associated with the NSG through the ID provided by the NSG module.

Using the NSG module output introduces an explicit dependency between the module deployments while avoiding hard-coded resource IDs.

### Parameters and Resource Tagging
A **[.bicepparam](../iac/main.bicepparam)** file separates environment-specific values from the resource definitions. Parameters configure location, naming, address prefixes and a deploymentStage parameter that controls the Stage resource tag during controlled-change testing.

|Parameter|Initial Configuration|
|---|---|
|`location`|`swedencentral`|
|`namePrefix`|`iaclab`|
|`vnetPrefix`|`10.40.0.0/16`|
|`subnetPrefix`|`10.40.1.0/24`|
|`deploymentStage`|`initial`|

> The `deploymentStage` parameter is subsequently changed to `reviewed` to demonstrate updating an existing resource through the declared template configuration.

## Azure CLI Deployment and Validation

### Local Bicep Validation
Bicep linting and compilation are used to identify template issues before any Azure resource changes. The parameter file is also compiled to verify that its values and references are compatible with the main template.

```powershell
az bicep lint --file .\iac\main.bicep
az bicep build --file .\iac\main.bicep
az bicep build-params --file .\iac\main.bicepparam
```

<img src="../Images/Lint-Build%20Template%20Validation.png" width="1000"/>

### Isolated Test Resource Group
Before deployment, a dedicated resource group is created in Sweden Central. Existing lab resources are not targeted or modified.

```powershell
az group create `
    --name rg-hybridlab-iac-test-01 `
    --location swedencentral
```

### Azure Resource Manager Validation and What-If
Azure Resource Manager validation checks the proposed deployment in the target resource group. A `What-If` preview is then used to review which resources would be created or modified.

```powershell
az deployment group validate `
    --resource-group rg-hybridlab-iac-test-01 `
    --parameters .\iac\main.bicepparam

az deployment group what-if `
    --resource-group rg-hybridlab-iac-test-01 `
    --parameters .\iac\main.bicepparam
```

<img src="../Images/What-If%20Preview_main.bicepparam.png" width="1000"/>

### Network Deployment
After reviewing the preview, the main Bicep template is deployed to the temporary resource group using Azure CLI.

```powershell
az deployment group create `
    --name phase7-network-initial `
    --resource-group rg-hybridlab-iac-test-01 `
    --parameters .\iac\main.bicepparam
```

The deployment result and resource configuration are verified through Azure CLI and the Azure portal.

|Resource|Observed Result|
|---|---|
|Virtual Network|`vnet-iaclab-01`, `10.40.0.0/16`|
|Workload Subnet|`snet-iaclab-workloads-01`, `10.40.1.0/24`|
|Network Security Group|`nsg-iaclab-01`|
|Subnet NSG Association|Subnet references `nsg-iaclab-01`|
|Deployment State|`Succeeded`|

<img src="../Images/Vnet-NSG%20Portal%20Validation.png" width="1000"/>

### Repeatability and Parameterisation
The same Bicep deployment is previewed and executed again to verify that it converges on the declared configuration without creating a second network. A controlled parameter change is then introduced by updating `deploymentStage` from `initial` to `reviewed`. `What-If` is used to inspect the proposed changes before the updated template is deployed.

The resulting resource tags are checked to confirm that the change was applied without changing the network address space, subnet or resource names.

<img src="../Images/Vnet_Reviewed.png" width="1000"/>

### Windows Server VM Template
A separate `vm.bicep` file defines a Windows Server 2025 test VM named `AZ-IAC01`. The template includes a configurable VM size, private network interface, managed OS disk and a secure administrator password parameter, with Trusted Launch, Secure Boot and vTPM configured.

The compute template is deliberately not referenced by the main network deployment, ensuring the networking exercise does not automatically provision chargeable compute resources.

```powershell
az bicep lint --file .\iac\vm.bicep
az bicep build --file .\iac\vm.bicep
```

<img src="../Images/Lint-Build%20VM%20Validation.png" width="1000"/>

> **Cost Decision:** Phase 1 already demonstrated deployment and administration of an Azure Windows Server VM. The Phase 7 compute template is intended to demonstrate Bicep resource modelling; a second VM is not required. Successful linting and compilation do not establish that the subscription can provision the selected image or VM size.

## GitHub Actions Automation

### Repository and Workflow Configuration
The Bicep source files are placed in the **[iac/](../iac)** folder and a workflow is defined in **[.github/workflows/bicep-ci.yml](../.github/workflows/bicep-ci.yml)**.

GitHub Actions runs the Bicep validation job when relevant files are pushed or submitted through a pull request. The validation job checks out the repository, installs the Bicep tooling, lints the source files and compiles the main template, parameter file and optional VM template.

<img src="../Images/GitHub%20Actions.png" width="1000"/>

> **CI Decision:** Template validation is separated from Azure authentication. Pull request and push events do not require Azure credentials and cannot deploy cloud resources through the supplied workflow.

### Pull Request Validation
A dedicated feature branch is used to submit the Phase 7 IaC files. A pull request into `main` triggers the GitHub Actions validation job, allowing the template compilation results to be reviewed before the changes are merged.

|Validation|Result|
|---|---|
|Bicep Main Template Lint|`No blocking errors`|
|Main Template Compilation|`Successful`|
|Parameter File Compilation|`Successful`|
|VM Template Lint and Build|`Successful`|
|Azure Preview on Pull Request|`Skipped`, `manual only`|

<img src="../Images/Pull-Merge%20Request.png" width="1000"/>

### Microsoft Entra Workload Identity Federation
A dedicated Microsoft Entra application is used for secure authentication between GitHub Actions and Azure. An OIDC federated credential allows the workflow to obtain an Azure access token without storing a long-lived client secret in GitHub.

The federated identity is tied to the GitHub repository and the `iac-test` environment.

|Setting|Configuration|
|---|---|
|Application Registration|`app-hybridlab-github-iac-01`|
|Credential Type|Federated identity credential (OIDC)|
|GitHub Repository|`simonbaron-it/HomeLab-AzureHybrid`|
|GitHub Environment|`iac-test`|
|Subject|`repo:simonbaron-it@283626900/HomeLab-AzureHybrid@1434418510:environment:iac-test`|
|Azure Permission Scope|`rg-hybridlab-iac-test-01` only|
|Azure Role|`Contributor` on the isolated test resource group|
|Client Secret|Not required|

> **Security Decision:** The application is granted access only to the temporary test resource group. It is not assigned subscription-wide Contributor permissions and does not receive permissions over the original hybrid lab resource group.

<img src="../Images/Entra%20ID%20Credential.png" width="1000"/>

### GitHub Environment and Manual Azure What-If
A GitHub environment named `iac-test` holds the configuration values required by the Azure Login action. The workflow uses the azure/login action with OIDC to authenticate using the application's client ID, tenant ID and subscription ID.

|GitHub Environment Variable|Purpose|
|---|---|
|`AZURE_CLIENT_ID`|Application ID for the federated identity|
|`AZURE_TENANT_ID`|Microsoft Entra tenant identifier|
|`AZURE_SUBSCRIPTION_ID`|Target Azure subscription|
|`AZURE_RESOURCE_GROUP`|`rg-hybridlab-iac-test-01`|

The Azure-connected preview job runs only following a manual `workflow_dispatch` on `main` and targets the disposable group using `az deployment group what-if`. The workflow does not execute `az deployment group create`.

## Validation Summary

|Validation|Result|
|---|---|
|Azure CLI and Bicep Tooling|Azure CLI and Bicep installed and operational|
|Correct Subscription Context|`Baron Lab Subscription`|
|Bicep Lint and Compilation|Main template linted and compiled successfully|
|Parameter File Validation|Bicep parameter file compiled successfully|
|ARM Validation and Initial What-If|`What-If` confirmed expected resource creation|
|Temporary VNet, Subnet and NSG Deployment|VNet, subnet and NSG deployed successfully|
|Subnet NSG Association|Workload subnet successfully associated with `nsg-iaclab-01`|
|Repeatable Deployment|Redeployment succeeded, no duplicate resources created|
|Parameter-Based Tag Update|`Stage` resource tag successfully updated from `initial` to `reviewed` using the `deploymentStage` parameter.|
|Windows Server VM Template Compilation|VM template linted and compiled, VM not deployed|
|GitHub Pull Request Validation|PR merged, automated Bicep validation succeeded|
|OIDC Federation and Scoped RBAC|OIDC authentication passed, RBAC scope verified|
|Manual GitHub Actions What-If|Manual Azure `What-If` completed without deployment|
|Temporary Resource Cleanup|Test resource group deleted|
|Existing Hybrid Resources Unaffected|Existing infrastructure unchanged|

## Security and Operational Considerations

### Automation Security
The implementation is designed to make Azure deployments more consistent and auditable without weakening the existing infrastructure security controls.

Key considerations included:
- Verifying the active Azure subscription and resource group before executing deployment commands.
- Restricting Bicep testing to a dedicated resource group and separate network address space.
- Using linting, Azure Resource Manager validation and `What-If` before applying infrastructure changes.
- Retaining source files and parameter values in GitHub to support review and reproducibility.
- Running automatic validation without Azure authentication or deployment permissions.
- Restricting Azure-connected GitHub Actions execution to a manual workflow on `main`.
- Using Microsoft Entra workload identity federation rather than storing a GitHub client secret.
- Assigning the GitHub service principal permissions at the test resource group scope only.
- Keeping VM administrative credentials out of Bicep source files, parameter files and repository commits.
- Avoiding public inbound RDP access or public IP resources in the test network deployment.
- Reviewing screenshots and workflow logs before publication to avoid exposing unnecessary identifiers or sensitive information.

### Cost Management
The £20 monthly Azure budget established in Phase 1 remains the reference point. Phase 7 is limited to temporary network infrastructure and does not require additional running VMs, Azure Monitor, Azure Files, VPN Gateway or Azure Backup resources.

The Bicep VNet, subnet and NSG exercise is selected because these constructs do not generally incur standalone hourly charges. Any associated services or traffic could introduce charges, so the deployed resources and Cost Management data are reviewed before cleanup.

A second Windows Server VM is not deployed as part of the core exercise. The existing `AZ-LAB01` VM is retained and deallocated outside planned use, although its managed disk may continue to incur charges.

## Phase 7 Summary
Phase 7 introduced Infrastructure as Code and deployment automation to the existing hybrid Azure environment, demonstrating repeatable infrastructure configuration, automated validation and secure deployment workflows using Azure Bicep, Azure CLI and GitHub Actions.

- **Infrastructure as Code:** Developed modular Bicep templates to define Azure networking resources, including a Virtual Network, subnet and Network Security Group. Used parameter files to separate deployment configuration from infrastructure definitions and created an additional Windows Server VM template for validation without provisioning further compute resources.
- **Deployment Validation:** Successfully completed Bicep linting and compilation, using Azure Resource Manager validation and What-If previews to assess proposed infrastructure changes before deployment. An additional authenticated `What-If` preview was successfully executed through GitHub Actions.
- **Repeatability:** Implemented parameterised infrastructure definitions to support consistent deployments and controlled configuration changes, including resource tagging, within an isolated test environment.
- **GitHub Actions:** Published the Bicep source files through a dedicated Git feature branch and Pull Request, successfully validating template compilation through an automated CI workflow before and after merging into `main`.
- **Identity and Security:** Configured a restricted GitHub environment and Microsoft Entra workload identity federation, enabling successful OIDC-based Azure authentication without stored client secrets. Restricted automated Azure previews to manually triggered workflows targeting the isolated test environment.
- **Cost Management:** Used a dedicated temporary resource group for infrastructure testing, avoided deploying an additional Windows Server VM and retained the existing £20 monthly Azure budget to minimise unnecessary cloud expenditure.
