# AKS + KAITO + NVIDIA GPU FinOps Starter (`azd` Template)

[![Open in GitHub Codespaces](https://img.shields.io/static/v1?style=for-the-badge&label=GitHub+Codespaces&message=Open&color=brightgreen&logo=github)](https://codespaces.new/ReiJr/azd-aks-kaito-finops-starter)
[![Azure Developer CLI](https://img.shields.io/badge/azd-Template-0078D4?style=for-the-badge&logo=microsoftazure)](https://learn.microsoft.com/en-us/azure/developer/azure-developer-cli/)
[![License](https://img.shields.io/badge/License-MIT-blue.svg?style=for-the-badge)](./LICENSE)

An **Azure Developer CLI (`azd`)** Bicep starter template that provisions a production-ready **Azure Kubernetes Service (AKS)** foundation with:

- **KAITO (AI Toolchain Operator)** enabled natively on AKS for declarative open-weight LLM inference (**vLLM**)
- **Azure Monitor Managed Service for Prometheus** pre-wired via Data Collection Rules (DCR/DCE)
- **Azure Managed Grafana** linked with Managed Identity RBAC (`Monitoring Data Reader`)
- **Curated NVIDIA DCGM Exporter scraping** (`ama-metrics-settings-configmap`) including `DCGM_FI_DEV_CLOCK_THROTTLE_REASONS`
- **Production SRE & FinOps alerting rules** (`vllm:kv_cache_usage_perc`, Loaded-but-Idle vs. Empty GPU classification, NVIDIA `Xid` hardware errors, and portable thermal/HW throttling)
- **Ready-to-import Grafana FinOps Dashboard JSON**

---

## Architecture

![AKS + KAITO + NVIDIA GPU FinOps Architecture](./docs/images/architecture.png)

```text
azd up
 ├── Subscription Scope Bicep (infra/main.bicep)
 │   ├── Azure Kubernetes Service (AKS) + OIDC + Workload Identity + Cilium
 │   │   ├── AI Toolchain Operator Add-on (KAITO — kaito.sh/v1beta1)
 │   │   └── Managed Prometheus Metrics + ama-metrics DCGM Keep-List
 │   ├── Azure Monitor Workspace (Managed Service for Prometheus) + DCR/DCE
 │   └── Azure Managed Grafana (SystemAssigned MI -> Monitoring Data Reader)
 └── Post-Provision Hook (scripts/postprovision.sh | .ps1)
     ├── Applies manifests/ama-metrics-dcgm-configmap.yaml (kube-system)
     └── Optional: Deploys manifests/workspace-phi4-vllm-tuned.yaml (Phi-4 Mini vLLM)
```

---

## Prerequisites

- [Azure Developer CLI (`azd`)](https://learn.microsoft.com/en-us/azure/developer/azure-developer-cli/install-azd)
- [Azure CLI (`az`)](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli)
- [`kubectl`](https://kubernetes.io/docs/tasks/tools/)
- An Azure subscription with permissions to create Resource Groups, AKS, Azure Monitor, Managed Grafana, and Role Assignments (plus GPU VM quota such as `Standard_NC24ads_A100_v4` when deploying the optional KAITO Workspace).

---

## Quickstart

```bash
# 1. Initialize the template
azd init -t ReiJr/azd-aks-kaito-finops-starter

# 2. Authenticate to Azure
azd auth login

# 3. Provision AKS + KAITO + Managed Prometheus + Managed Grafana + DCGM scrape config
azd up
```

> **Cost-safe default:** By default, `deploySampleKaitoWorkspace` is set to `false` in `infra/main.parameters.json` so `azd up` provisions the AKS + KAITO + Observability baseline **without immediately billing a GPU VM**. When you are ready to deploy the sample Phi-4 Mini vLLM Workspace:
>
> ```bash
> kubectl apply -f manifests/workspace-phi4-vllm-tuned.yaml
> kubectl get workspace -n ai-inference -w
> ```

### Import the FinOps Dashboard into Azure Managed Grafana

`azd up` automatically assigns the built-in **`Grafana Admin`** role to the deploying Entra ID principal (`${AZURE_PRINCIPAL_ID}`) on the provisioned Azure Managed Grafana instance.

1. Open the `AZURE_GRAFANA_ENDPOINT` URL printed at the end of `azd up`.
2. Go to **Dashboards -> New -> Import**.
3. Upload [`manifests/grafana-aks-kaito-finops-dashboard.json`](./manifests/grafana-aks-kaito-finops-dashboard.json) and select your pre-linked **Azure Monitor Workspace** Prometheus data source.

> **Granting Grafana access to additional teammates (or manual Bicep deployments):**
> If another user sees `You do not have any required Grafana role assigned` when opening `AZURE_GRAFANA_ENDPOINT`, assign `Grafana Admin` (or `Grafana Editor` for dashboard-only access) on the Managed Grafana resource:
>
> ```bash
> GRAFANA_ID=$(az resource show \
>   --resource-group "$AZURE_RESOURCE_GROUP" \
>   --name "$AZURE_GRAFANA_NAME" \
>   --resource-type "Microsoft.Dashboard/grafana" \
>   --query id -o tsv)
>
> az role assignment create \
>   --assignee "<user-upn-or-object-id>" \
>   --role "Grafana Admin" \
>   --scope "$GRAFANA_ID"
> ```

### Audit GPU Spend Live with MCP

Pair this cluster with **[ReiJr/azure-gpu-finops-mcp](https://github.com/ReiJr/azure-gpu-finops-mcp)** and **[ReiJr/azure-nvidia-ai-skills](https://github.com/ReiJr/azure-nvidia-ai-skills)** to query live **Azure Retail Prices API** rates and run automated FinOps audits directly from GitHub Copilot, Google Antigravity, Gemini CLI, or Claude Code.

---

## Clean Up Resources

To avoid ongoing Azure charges when you finish testing, remove the entire Resource Group cleanly with:

```bash
azd down --purge
```

---

## Related Open-Source Ecosystem

- **MCP Server (Live Azure GPU Pricing & FinOps Audits):** [ReiJr/azure-gpu-finops-mcp](https://github.com/ReiJr/azure-gpu-finops-mcp)
- **Cross-Agent Skills Pack:** [ReiJr/azure-nvidia-ai-skills](https://github.com/ReiJr/azure-nvidia-ai-skills)
- **Upstream CNCF KAITO Cookbook Recipe:** [kaito-project/kaito-cookbook#15](https://github.com/kaito-project/kaito-cookbook/pull/15)
- **Series Blog & Deep-Dive Guide:** [Azure & NVIDIA AI Engineering](https://azure-nvidia-ai.hashnode.dev/)

## License

MIT License — see [LICENSE](./LICENSE).
