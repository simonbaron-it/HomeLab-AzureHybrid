targetScope = 'resourceGroup'

@description('Azure region for the disposable Phase 7 networking resources.')
param location string = resourceGroup().location

@description('Short naming prefix for this isolated deployment.')
@minLength(3)
@maxLength(12)
param namePrefix string = 'iaclab'

@description('VNet address prefix: must not overlap the existing 10.30.0.0/16 VNet.')
param vnetPrefix string = '10.40.0.0/16'

@description('Subnet address prefix inside the test VNet.')
param subnetPrefix string = '10.40.1.0/24'

@description('A harmless tag value to demonstrate parameter-driven updates.')
param deploymentStage string = 'initial'

var resourceTags = {
  Project: 'HomeLab-AzureHybrid'
  Environment: 'Lab'
  Phase: '7'
  ManagedBy: 'Bicep'
  Stage: deploymentStage
}

module networkSecurityGroup './modules/nsg.bicep' = {
  name: 'deploy-${namePrefix}-nsg'
  params: {
    location: location
    namePrefix: namePrefix
    tags: resourceTags
  }
}

module virtualNetwork './modules/network.bicep' = {
  name: 'deploy-${namePrefix}-vnet'
  params: {
    location: location
    namePrefix: namePrefix
    vnetPrefix: vnetPrefix
    subnetPrefix: subnetPrefix
    nsgId: networkSecurityGroup.outputs.nsgId
    tags: resourceTags
  }
}

output vnetName string = virtualNetwork.outputs.vnetName
output subnetName string = virtualNetwork.outputs.subnetName
output nsgName string = networkSecurityGroup.outputs.nsgName
output subnetId string = virtualNetwork.outputs.subnetId
