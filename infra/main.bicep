targetScope = 'subscription'

@minLength(1)
@maxLength(64)
@description('Name of the azd environment (used to generate unique Azure resource names).')
param environmentName string

@minLength(1)
@description('Primary Azure region for all resources (ensure GPU VM quota availability, e.g., eastus, eastus2, westus3).')
param location string

@description('Optional resource group name override.')
param resourceGroupName string = ''

@description('Kubernetes version for AKS (leave empty for Azure region default).')
param kubernetesVersion string = ''

@description('System node pool VM size (non-GPU control/system workloads).')
param systemNodeVmSize string = 'Standard_D4ds_v6'

@description('Enable deploying the sample KAITO Workspace during postprovision hook (provisions a GPU node).')
param deploySampleKaitoWorkspace bool = false

@description('Entra ID object ID of the deploying user or service principal to grant Grafana Admin access (auto-populated by azd via AZURE_PRINCIPAL_ID).')
param principalId string = ''

@description('Optional Entra ID principal type for the Grafana Admin role assignment (User, ServicePrincipal, or Group). Leave empty to let ARM infer it.')
@allowed([
  ''
  'User'
  'ServicePrincipal'
  'Group'
])
param principalType string = ''

var abbrs = {
  resourceGroup: 'rg-'
  aks: 'aks-'
  monitorWorkspace: 'amw-'
  grafana: 'amg-'
}

var resourceToken = toLower(uniqueString(subscription().id, environmentName, location))
var tags = {
  'azd-env-name': environmentName
  template: 'azd-aks-kaito-finops-starter'
}

resource rg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: !empty(resourceGroupName) ? resourceGroupName : '${abbrs.resourceGroup}${environmentName}'
  location: location
  tags: tags
}

module monitoring './modules/monitoring.bicep' = {
  name: 'monitoring'
  scope: rg
  params: {
    location: location
    tags: tags
    monitorWorkspaceName: '${abbrs.monitorWorkspace}${resourceToken}'
    grafanaName: '${abbrs.grafana}${take(resourceToken, 16)}'
    principalId: principalId
    principalType: principalType
  }
}

module aksKaito './modules/aks-kaito.bicep' = {
  name: 'aks-kaito'
  scope: rg
  params: {
    location: location
    tags: tags
    clusterName: '${abbrs.aks}${resourceToken}'
    dnsPrefix: 'aks-${resourceToken}'
    kubernetesVersion: kubernetesVersion
    systemNodeVmSize: systemNodeVmSize
    monitorWorkspaceId: monitoring.outputs.monitorWorkspaceId
  }
}

output AZURE_LOCATION string = location
output AZURE_RESOURCE_GROUP string = rg.name
output AKS_CLUSTER_NAME string = aksKaito.outputs.clusterName
output AZURE_MONITOR_WORKSPACE_ID string = monitoring.outputs.monitorWorkspaceId
output AZURE_PROMETHEUS_QUERY_ENDPOINT string = monitoring.outputs.prometheusQueryEndpoint
output AZURE_GRAFANA_NAME string = monitoring.outputs.grafanaName
output AZURE_GRAFANA_ENDPOINT string = monitoring.outputs.grafanaEndpoint
output DEPLOY_SAMPLE_KAITO_WORKSPACE bool = deploySampleKaitoWorkspace
