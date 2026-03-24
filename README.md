# AWS-MODULES — Hetzner K3s Infrastructure

Complete infrastructure-as-code for deploying a production-grade K3s Kubernetes cluster on Hetzner Cloud with EKS-style private architecture.

## Modules (Deploy Order)

| # | Module | What It Does |
|---|--------|-------------|
| 01 | **TERRAFORM-BACKEND-MODULE** | S3 bucket + DynamoDB table for Terraform state locking |
| 02 | **NETWORK-MODULE** | VPC, 3 public + 3 private subnets, 2 HA NAT gateways, bastion, K3s cluster |
| 03 | **CERT-MANAGER-MODULE** | cert-manager + Let's Encrypt ClusterIssuers (prod + staging) |
| 04 | **STORAGE-MODULE** | Hetzner CSI block volumes + Longhorn distributed storage |
| 05 | **MONITORING-MODULE** | Prometheus + Grafana + AlertManager on ops worker nodes |

## Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.5.0
- [kubectl](https://kubernetes.io/docs/tasks/tools/)
- AWS account (for S3 state backend only)
- [Hetzner Cloud](https://www.hetzner.com/cloud) account + API token (read/write)

## Step-by-Step Deployment

### Step 1 — Terraform Backend (one-time setup)

Creates the S3 bucket and DynamoDB lock table. Run this first, manually, with local state.

```bash
cd 01-TERRAFORM-BACKEND-MODULE/examples

# Edit the bucket name, region, and table name in main.tf
terraform init
terraform apply
```

Note the output `backend_config` — you'll paste this into the other modules.

---

### Step 2 — Network + K3s Cluster

Deploy VPC first, then K3s. They use separate state files in S3.

**2a. Deploy VPC:**

```bash
cd 02-NETWORK-MODULE/examples/vpc

# Configure your S3 backend in versions.tf (bucket, key, region)
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars — set hcloud_token, allowed_ssh_ips

terraform init
terraform apply
```

**2b. Deploy K3s:**

```bash
cd 02-NETWORK-MODULE/examples/k3s

# Configure your S3 backend in versions.tf
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars — set hcloud_token, vpc_state_bucket, vpc_state_key

terraform init
terraform apply
```

**2c. Get kubeconfig:**

```bash
eval "$(terraform output -raw kubeconfig_command)" > kubeconfig.yaml
export KUBECONFIG=$(pwd)/kubeconfig.yaml
kubectl get nodes
```

---

### Step 3 — cert-manager

Requires a running K3s cluster with kubectl access.

```hcl
# In your Terraform config:
provider "helm" {
  kubernetes {
    config_path = "path/to/kubeconfig.yaml"
  }
}

provider "kubernetes" {
  config_path = "path/to/kubeconfig.yaml"
}

module "cert_manager" {
  source = "git::https://github.com/your-org/AWS-MODULES.git//03-CERT-MANAGER-MODULE/modules/cert-manager?ref=v1.0.0"

  letsencrypt_email = "admin@example.com"
  replica_count     = 2
}
```

```bash
terraform init && terraform apply
```

---

### Step 4 — Persistent Storage

```hcl
module "storage" {
  source = "git::https://github.com/your-org/AWS-MODULES.git//04-STORAGE-MODULE/modules/persistent-storage?ref=v1.0.0"

  hcloud_token          = var.hcloud_token
  enable_hetzner_csi    = true
  enable_longhorn       = true
  default_storage_class = "longhorn"
  longhorn_replica_count = 3
}
```

```bash
terraform init && terraform apply
```

After this, PVCs will auto-provision using Longhorn (replicated) or Hetzner volumes (block).

---

### Step 5 — Monitoring

```hcl
module "monitoring" {
  source = "git::https://github.com/your-org/AWS-MODULES.git//05-MONITORING-MODULE/modules/kube-prometheus?ref=v1.0.0"

  grafana_admin_password  = var.grafana_password
  prometheus_retention    = "30d"
  prometheus_storage_size = "50Gi"
  schedule_on_ops_workers = true
}
```

```bash
terraform init && terraform apply

# Access Grafana
kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80
# Open http://localhost:3000 (admin / your-password)
```

---

## Using Modules from Git

After pushing to your Git remote:

```bash
git remote add origin git@github.com:your-org/AWS-MODULES.git
git push -u origin main
git tag v1.0.0 && git push --tags
```

Reference any module:

```hcl
module "vpc" {
  source = "git::https://github.com/your-org/AWS-MODULES.git//02-NETWORK-MODULE/modules/hetzner-vpc?ref=v1.0.0"
}
```

Pin to a tag (`?ref=v1.0.0`) for stability. Use `?ref=main` for latest.

---

## Architecture

```
                          ┌──────────── Internet ────────────┐
                          │                                  │
                          ▼                                  ▼
┌──────────────────────────────────────────────────────────────────┐
│                    Hetzner Cloud Network (VPC)                   │
│                        10.0.0.0/16                               │
│                                                                  │
│  ┌──────────── Public Subnets (edge only) ─────────────┐        │
│  │  NAT-GW-1 ☁   NAT-GW-2 ☁   Bastion ☁            │        │
│  └─────────────────────────────────────────────────────┘        │
│                          │                                       │
│                    ┌─────┴─────┐                                 │
│                    │   LB  ☁  │  ← 6443, 80, 443               │
│                    └─────┬─────┘                                 │
│                          │                                       │
│  ┌──────────── Private Subnets (all K3s) ──────────────┐        │
│  │  Server×3 (CP)   App-Worker×2   Ops-Worker×2        │        │
│  │  No public IPs — outbound via NAT only               │        │
│  └──────────────────────────────────────────────────────┘        │
└──────────────────────────────────────────────────────────────────┘
```

## Worker Pools

| Pool | Scaling | Taint |
|------|---------|-------|
| **app-worker** | 1–10 (autoscaled) | None — runs application workloads |
| **ops-worker** | 0–6 (autoscaled) | `ops-only=true:NoSchedule` — monitoring, logging only |

## SSH Access

All nodes are private. Use the bastion as a jump host:

```bash
# Get bastion IP
BASTION=$(cd 02-NETWORK-MODULE/examples/vpc && terraform output -raw bastion_public_ip)

# Jump to a K3s server
ssh -J root@$BASTION -i <key> root@10.0.101.10

# Or use the built-in command
cd 02-NETWORK-MODULE/examples/k3s && terraform output -raw ssh_to_server_command
```

## Estimated Monthly Cost

| Resource | Type | Count | ~Cost |
|----------|------|-------|-------|
| NAT Gateways | cx22 | 2 | ~€8 |
| Bastion | cx22 | 1 | ~€4 |
| K3s Servers | cx32 | 3 | ~€36 |
| App Workers | cx32 | 2 | ~€24 |
| Ops Workers | cx22 | 2 | ~€8 |
| Load Balancer | lb11 | 1 | ~€6 |
| **Total** | | | **~€86/mo** |

## Destroy (reverse order)

```bash
# 5. Monitoring
cd 05-monitoring && terraform destroy

# 4. Storage
cd 04-storage && terraform destroy

# 3. cert-manager
cd 03-certmanager && terraform destroy

# 2b. K3s cluster
cd 02-NETWORK-MODULE/examples/k3s && terraform destroy

# 2a. VPC
cd 02-NETWORK-MODULE/examples/vpc && terraform destroy

# 1. Backend (only if decommissioning everything)
cd 01-TERRAFORM-BACKEND-MODULE/examples && terraform destroy
```

## License

MIT
