@description('Azure region for all resources.')
param location string

@description('Short prefix used in resource names.')
param namePrefix string

@description('Tags applied to every resource.')
param tags object

@description('Resource ID of the subnet the VM NIC joins.')
param subnetId string

@description('VM size. Default is a small burstable size to keep lab cost near zero.')
param vmSize string = 'Standard_B1s'

@description('Admin username for the Linux VM.')
param adminUsername string

@description('SSH public key for the admin user. Password authentication is disabled.')
param adminSshPublicKey string

var vmName = '${namePrefix}-vm01'
var nicName = '${namePrefix}-nic-vm01'

// No public IP is attached by default: the VM is reachable only from inside
// the VNet. This is a deliberate cost and exposure decision, documented in
// docs/architecture.md.
resource nic 'Microsoft.Network/networkInterfaces@2024-05-01' = {
  name: nicName
  location: location
  tags: tags
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: subnetId
          }
        }
      }
    ]
  }
}

resource vm 'Microsoft.Compute/virtualMachines@2024-07-01' = {
  name: vmName
  location: location
  tags: tags
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    storageProfile: {
      imageReference: {
        publisher: 'Canonical'
        offer: '0001-com-ubuntu-server-jammy'
        sku: '22_04-lts-gen2'
        version: 'latest'
      }
      osDisk: {
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'Standard_LRS'
        }
        deleteOption: 'Delete'
      }
    }
    osProfile: {
      computerName: vmName
      adminUsername: adminUsername
      linuxConfiguration: {
        disablePasswordAuthentication: true
        ssh: {
          publicKeys: [
            {
              path: '/home/${adminUsername}/.ssh/authorized_keys'
              keyData: adminSshPublicKey
            }
          ]
        }
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nic.id
          properties: {
            deleteOption: 'Delete'
          }
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
      }
    }
  }
}

output vmId string = vm.id
output vmName string = vm.name
output vmPrincipalId string = vm.identity.principalId
