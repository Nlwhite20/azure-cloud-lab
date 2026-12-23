targetScope = 'resourceGroup'

@description('Azure region. Defaults to the resource group location.')
param location string = resourceGroup().location

@description('Short prefix used in resource names. Lowercase letters and numbers, 3-8 characters.')
@minLength(3)
@maxLength(8)
param namePrefix string = 'azlab'

@description('VM size. Default is a small burstable size to keep lab cost near zero.')
param vmSize string = 'Standard_B1s'

@description('Admin username for the Linux VM.')
param adminUsername string = 'azureuser'

@description('SSH public key for the admin user. Supplied at deploy time from a local, uncommitted parameter file — never commit a real keypair or private key.')
param adminSshPublicKey string

@description('Optional email address for alert notifications. Leave empty to skip the action group.')
param alertEmailAddress string = ''

@description('Date (YYYY-MM-DD) by which this lab deployment should be torn down. Recorded as a tag.')
param teardownBy string = ''

var tags = {
  project: 'azure-cloud-lab'
  purpose: 'AZ-104 lab evidence'
  owner: 'Nicholas White'
  teardownBy: teardownBy
}

module network 'modules/network.bicep' = {
  name: 'network'
  params: {
    location: location
    namePrefix: namePrefix
    tags: tags
  }
}

module compute 'modules/compute.bicep' = {
  name: 'compute'
  params: {
    location: location
    namePrefix: namePrefix
    tags: tags
    subnetId: network.outputs.workloadSubnetId
    vmSize: vmSize
    adminUsername: adminUsername
    adminSshPublicKey: adminSshPublicKey
  }
}

module keyvault 'modules/keyvault.bicep' = {
  name: 'keyvault'
  params: {
    location: location
    namePrefix: namePrefix
    tags: tags
    allowedSubnetId: network.outputs.workloadSubnetId
    readerPrincipalId: compute.outputs.vmPrincipalId
  }
}

module monitoring 'modules/monitoring.bicep' = {
  name: 'monitoring'
  params: {
    location: location
    namePrefix: namePrefix
    tags: tags
    vmName: compute.outputs.vmName
    alertEmailAddress: alertEmailAddress
  }
}

output vnetId string = network.outputs.vnetId
output vmName string = compute.outputs.vmName
output keyVaultName string = keyvault.outputs.vaultName
output logAnalyticsWorkspaceName string = monitoring.outputs.workspaceName
