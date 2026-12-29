@description('Azure region for monitoring resources.')
param location string

@description('Resource tags.')
param tags object

@description('Azure Monitor Workspace name (Managed Service for Prometheus).')
param monitorWorkspaceName string

@description('Azure Managed Grafana instance name.')
param grafanaName string

@description('Optional Entra ID object ID of the deploying user or service principal to grant Grafana Admin access.')
param principalId string = ''

@description('Optional Entra ID principal type (User, ServicePrincipal, or Group). Leave empty to let ARM infer it.')
@allowed([
  ''
  'User'
  'ServicePrincipal'
  'Group'
])
param principalType string = ''

resource monitorWorkspace 'Microsoft.Monitor/accounts@2023-04-03' = {
  name: monitorWorkspaceName
  location: location
  tags: tags
  properties: {}
}

resource grafana 'Microsoft.Dashboard/grafana@2023-09-01' = {
  name: grafanaName
  location: location
  tags: tags
  sku: {
    name: 'Standard'
  }
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    publicNetworkAccess: 'Enabled'
    zoneRedundancy: 'Disabled'
    grafanaIntegrations: {
      azureMonitorWorkspaceIntegrations: [
        {
          azureMonitorWorkspaceResourceId: monitorWorkspace.id
        }
      ]
    }
  }
}

// Grant Azure Managed Grafana SystemAssigned identity Monitoring Data Reader on the Azure Monitor Workspace
var monitoringDataReaderRoleId = subscriptionResourceId(
  'Microsoft.Authorization/roleDefinitions',
  'b0d8363b-8ddd-447d-831f-62ca05bff136'
)

resource grafanaPrometheusRbac 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(monitorWorkspace.id, grafana.id, monitoringDataReaderRoleId)
  scope: monitorWorkspace
  properties: {
    roleDefinitionId: monitoringDataReaderRoleId
    principalId: grafana.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

// Grant the deploying user/principal Grafana Admin on Azure Managed Grafana so they can open the portal and import dashboards immediately
var grafanaAdminRoleId = subscriptionResourceId(
  'Microsoft.Authorization/roleDefinitions',
  '22926164-76b3-42b3-bc55-97df8dab3e41'
)

resource grafanaUserAdminRbac 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(principalId)) {
  name: guid(grafana.id, principalId, grafanaAdminRoleId)
  scope: grafana
  properties: {
    roleDefinitionId: grafanaAdminRoleId
    principalId: principalId
    principalType: !empty(principalType) ? principalType : null
  }
}

output monitorWorkspaceId string = monitorWorkspace.id
output prometheusQueryEndpoint string = monitorWorkspace.properties.metrics.prometheusQueryEndpoint
output grafanaName string = grafana.name
output grafanaEndpoint string = grafana.properties.endpoint
