// EXERCISE ONLY: lint/build this template by default.
// Deploying it creates a second chargeable Windows VM and managed disk.
// This template assumes the disposable networking resources already exist.
targetScope = 'resourceGroup'

param location string = resourceGroup().location

@description('Temporary VM name; distinct from the existing AZ-LAB01.')
param vmName string = 'AZ-IAC01'

@description('Check regional size availability and subscription quota before deploying.')
param vmSize string = 'Standard_B2s_v2'

param adminUsername string = 'labadmin'

@secure()
param adminPassword string

param existingVnetName string = 'vnet-iaclab-01'
param existingSubnetName string = 'snet-iaclab-workloads-01'

resource existingVnet 'Microsoft.Network/virtualNetworks@2024-05-01' existing = {
  name: existingVnetName
}

resource existingSubnet 'Microsoft.Network/virtualNetworks/subnets@2024-05-01' existing = {
  parent: existingVnet
  name: existingSubnetName
}

resource nic 'Microsoft.Network/networkInterfaces@2024-05-01' = {
  name: '${toLower(vmName)}-nic-01'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: existingSubnet.id
          }
        }
      }
    ]
  }
}

resource vm 'Microsoft.Compute/virtualMachines@2024-07-01' = {
  name: vmName
  location: location
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    osProfile: {
      computerName: vmName
      adminUsername: adminUsername
      adminPassword: adminPassword
      windowsConfiguration: {
        provisionVMAgent: true
        enableAutomaticUpdates: true
      }
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftWindowsServer'
        offer: 'WindowsServer'
        sku: '2025-datacenter-g2'
        version: 'latest'
      }
      osDisk: {
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'StandardSSD_LRS'
        }
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nic.id
        }
      ]
    }
    securityProfile: {
      securityType: 'TrustedLaunch'
      uefiSettings: {
        secureBootEnabled: true
        vTpmEnabled: true
      }
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
      }
    }
  }
}

output vmName string = vm.name
