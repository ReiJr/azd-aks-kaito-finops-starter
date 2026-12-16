$ErrorActionPreference = "Stop"

Write-Host "==> Connecting kubectl to AKS cluster: $env:AKS_CLUSTER_NAME (RG: $env:AZURE_RESOURCE_GROUP)"
az aks get-credentials `
  --resource-group $env:AZURE_RESOURCE_GROUP `
  --name $env:AKS_CLUSTER_NAME `
  --overwrite-existing

Write-Host "==> Creating ai-inference namespace and enabling curated NVIDIA DCGM scrape in kube-system"
kubectl create namespace ai-inference --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f ./manifests/ama-metrics-dcgm-configmap.yaml

if ($env:DEPLOY_SAMPLE_KAITO_WORKSPACE -eq "true") {
    Write-Host "==> Deploying sample KAITO Phi-4 Mini vLLM Workspace (this provisions a GPU node)"
    kubectl apply -f ./manifests/workspace-phi4-vllm-tuned.yaml
} else {
    Write-Host "==> Skipping sample GPU Workspace by default (run: kubectl apply -f manifests/workspace-phi4-vllm-tuned.yaml when ready)"
}

Write-Host "==> Done! Import manifests/grafana-aks-kaito-finops-dashboard.json into Azure Managed Grafana: $env:AZURE_GRAFANA_ENDPOINT"
