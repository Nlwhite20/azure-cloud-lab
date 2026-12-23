@description('Azure region for all resources.')
param location string

@description('Short prefix used in resource names.')
param namePrefix string

@description('Tags applied to every resource.')
param tags object

@description('Resource ID of the subnet allowed through the Key Vault firewall (service endpoint).')
param allowedSubnetId string

@description('Principal ID (VM managed identity) granted Key Vault Secrets User.')
param readerPrincipalId string

// Key Vault names must be globally unique, 3-24 chars, alphanumeric and hyphens.
var vaultName = take('${namePrefix}-kv-${uniqueString(resourceGroup().id)}', 24)

// Built-in role: Key Vault Secrets User
var keyVaultSecretsUserRoleId = 'b86a8fe4-44ce-4948-aee5-eccb2c155cd2'

resource vault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: vaultName
  location: location
  tags: tags
  properties: {
    tenantId: subscription().tenantId
    sku: {
      family: 'A'
      name: 'standard'
    }
    // RBAC permission model (not access policies) — least privilege via
    // Azure RBAC role assignments.
    enableRbacAuthorization: true
    enableSoftDelete: true
    softDeleteRetentionInDays: 7
    // Purge protection is intentionally off for this lab so teardown and
    // rebuild cycles are not blocked by name retention. This is a lab-only
    // trade-off, recorded in docs/risk-register.md; production vaults
    // should enable it.
    enablePurgeProtection: false
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices'
      virtualNetworkRules: [
        {
          id: allowedSubnetId
        }
      ]
    }
  }
}

resource secretsReaderAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(vault.id, readerPrincipalId, keyVaultSecretsUserRoleId)
  scope: vault
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', keyVaultSecretsUserRoleId)
    principalId: readerPrincipalId
    principalType: 'ServicePrincipal'
  }
}

output vaultId string = vault.id
output vaultName string = vault.name
output vaultUri string = vault.properties.vaultUri
