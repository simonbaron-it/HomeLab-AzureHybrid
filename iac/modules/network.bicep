targetScope = 'resourceGroup'

param location string
param namePrefix string
param vnetPrefix string
param subnetPrefix string
param nsgId string
param tags object

resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: 'vnet-${namePrefix}-01'
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [vnetPrefix]
    }
  }
}

resource subnet 'Microsoft.Network/virtualNetworks/subnets@2024-05-01' = {
  parent: vnet
  name: 'snet-${namePrefix}-workloads-01'
  properties: {
    addressPrefix: subnetPrefix
    networkSecurityGroup: {
      id: nsgId
    }
  }
}

output vnetName string = vnet.name
output subnetName string = subnet.name
output subnetId string = subnet.id
