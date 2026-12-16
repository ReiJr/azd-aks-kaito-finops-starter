#!/usr/bin/env sh
set -eu

echo "==> Connecting kubectl to AKS cluster: ${AKS_CLUSTER_NAME} (RG: ${AZURE_RESOURCE_GROUP})"
az aks get-credentials \
  --resource-group "${AZURE_RESOURCE_GROUP}" \
  --name "${AKS_CLUSTER_NAME}" \
  --overwrite-existing

echo "==> Creating ai-inference namespace and enabling curated NVIDIA DCGM scrape in kube-system"
kubectl create namespace ai-inference --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f ./manifests/ama-metrics-dcgm-configmap.yaml

if [ "${DEPLOY_SAMPLE_KAITO_WORKSPACE:-false}" = "true" ]; then
  echo "==> Deploying sample KAITO Phi-4 Mini vLLM Workspace (this provisions a GPU node)"
  kubectl apply -f ./manifests/workspace-phi4-vllm-tuned.yaml
else
  echo "==> Skipping sample GPU Workspace by default (set deploySampleKaitoWorkspace=true or run: kubectl apply -f manifests/workspace-phi4-vllm-tuned.yaml)"
fi

echo "==> Done! Import manifests/grafana-aks-kaito-finops-dashboard.json into Azure Managed Grafana: ${AZURE_GRAFANA_ENDPOINT:-}"
