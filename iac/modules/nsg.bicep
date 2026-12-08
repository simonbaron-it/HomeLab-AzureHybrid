targetScope = 'resourceGroup'

param location string
param namePrefix string
param tags object

resource nsg 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: 'nsg-${namePrefix}-01'
  location: location
  tags: tags
  properties: {
    // Keep Azure default rules; no public inbound RDP exception is created.
    securityRules: []
  }
}

output nsgName string = nsg.name
output nsgId string = nsg.id
