@description('Azure region for all resources.')
param location string

@description('Short prefix used in resource names.')
param namePrefix string

@description('Tags applied to every resource.')
param tags object

@description('Name of the VM the alert rule and diagnostic setting target.')
param vmName string

@description('Optional email address for alert notifications. Leave empty to skip the action group; no personal address is committed to this repo.')
param alertEmailAddress string = ''

resource vm 'Microsoft.Compute/virtualMachines@2024-07-01' existing = {
  name: vmName
}

var workspaceName = '${namePrefix}-law'
var actionGroupName = '${namePrefix}-ag'
var cpuAlertName = '${namePrefix}-alert-vm-cpu'

resource workspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: workspaceName
  location: location
  tags: tags
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
    features: {
      enableLogAccessUsingOnlyResourcePermissions: true
    }
  }
}

// VM platform metrics into Log Analytics.
resource vmDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: '${namePrefix}-diag-vm'
  scope: vm
  properties: {
    workspaceId: workspace.id
    metrics: [
      {
        category: 'AllMetrics'
        enabled: true
      }
    ]
  }
}

resource actionGroup 'Microsoft.Insights/actionGroups@2023-01-01' = if (!empty(alertEmailAddress)) {
  name: actionGroupName
  location: 'global'
  tags: tags
  properties: {
    groupShortName: 'azlab'
    enabled: true
    emailReceivers: [
      {
        name: 'lab-owner'
        emailAddress: alertEmailAddress
        useCommonAlertSchema: true
      }
    ]
  }
}

resource cpuAlert 'Microsoft.Insights/metricAlerts@2018-03-01' = {
  name: cpuAlertName
  location: 'global'
  tags: tags
  properties: {
    description: 'VM average CPU above 80% for 5 minutes (lab test alert).'
    severity: 3
    enabled: true
    scopes: [
      vm.id
    ]
    evaluationFrequency: 'PT1M'
    windowSize: 'PT5M'
    criteria: {
      'odata.type': 'Microsoft.Azure.Monitor.SingleResourceMultipleMetricCriteria'
      allOf: [
        {
          criterionType: 'StaticThresholdCriterion'
          name: 'CpuHigh'
          metricNamespace: 'Microsoft.Compute/virtualMachines'
          metricName: 'Percentage CPU'
          operator: 'GreaterThan'
          threshold: 80
          timeAggregation: 'Average'
        }
      ]
    }
    actions: empty(alertEmailAddress) ? [] : [
      {
        actionGroupId: actionGroup.id
      }
    ]
  }
}

output workspaceId string = workspace.id
output workspaceName string = workspace.name
output cpuAlertId string = cpuAlert.id
