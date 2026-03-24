# Hetzner K3s Infrastructure — Terraform Modules

Reusable Terraform modules for Hetzner Cloud. Use them just like `terraform-aws-modules` — call from your GitHub repo.

```
AWS-MODULES/
├── 01-TERRAFORM-BACKEND-MODULE/   → S3 + DynamoDB for state
├── 02-NETWORK-MODULE/             → VPC + K3s cluster
│   ├── modules/hetzner-vpc/       → Network, subnets, NAT, bastion
│   └── modules/hetzner-k3s/       → K3s control plane + workers
├── 03-CERT-MANAGER-MODULE/        → TLS certs (Let's Encrypt)
├── 04-STORAGE-MODULE/             → Hetzner CSI + Longhorn
└── 05-MONITORING-MODULE/          → Prometheus + Grafana
```

---

## Step 0: Push This Repo to GitHub

```bash
cd /Users/govinsar/Desktop/AWS-MODULES

# Replace YOUR-USERNAME with your GitHub username
git remote add origin git@github.com:YOUR-USERNAME/AWS-MODULES.git
git push -u origin main

# Tag a version (modules will reference this tag)
git tag v1.0.0
git push --tags
```

> **After this, replace `YOUR-USERNAME` in all examples below with your actual GitHub username.**

---

## Step 1: Create Terraform Backend

Create a new folder anywhere on your machine (e.g. `~/infra/01-backend/`) and create `main.tf`:

```hcl
# ~/infra/01-backend/main.tf

provider "aws" {
  region = "eu-central-1"
}

module "backend" {
  source = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//01-TERRAFORM-BACKEND-MODULE/modules/s3-backend?ref=v1.0.0"

  bucket_name         = "my-hetzner-tfstate"           # CHANGE — must be globally unique
  dynamodb_table_name = "terraform-locks"
  environment         = "prod"

  tags = {
    Project = "hetzner-k3s"
  }
}

output "bucket_name" {
  value = module.backend.bucket_name
}
```

```bash
cd ~/infra/01-backend
terraform init
terraform apply
```

> Save the bucket name — you'll use it in every step below.

---

## Step 2: Deploy VPC

Create `~/infra/02-vpc/main.tf`:

```hcl
# ~/infra/02-vpc/main.tf

terraform {
  backend "s3" {
    bucket         = "my-hetzner-tfstate"              # Your bucket from Step 1
    key            = "hetzner-vpc/terraform.tfstate"
    region         = "eu-central-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}

provider "hcloud" {
  token = var.hcloud_token
}

variable "hcloud_token" {
  type      = string
  sensitive = true
}

module "vpc" {
  source = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//02-NETWORK-MODULE/modules/hetzner-vpc?ref=v1.0.0"

  hcloud_token = var.hcloud_token
  name         = "production"
  environment  = "prod"
  location     = "fsn1"

  # Defaults: 3 public subnets + 3 private subnets + 2 NAT gateways + bastion
  # Override any of these if you want:
  # network_cidr            = "10.0.0.0/16"
  # nat_gateway_count       = 2
  # nat_gateway_server_type = "cx22"
  # enable_bastion          = true
  # bastion_server_type     = "cx22"
  # allowed_ssh_ips         = ["YOUR.IP.ADDRESS/32"]

  labels = {
    project     = "k3s"
    environment = "prod"
  }
}

# ── Outputs (needed by K3s module in Step 3) ──

output "network_id"           { value = module.vpc.network_id }
output "network_name"         { value = module.vpc.network_name }
output "ssh_key_id"           { value = module.vpc.ssh_key_id }
output "ssh_key_name"         { value = module.vpc.ssh_key_name }
output "firewall_private_id"  { value = module.vpc.firewall_private_id }
output "firewall_private_name" { value = module.vpc.firewall_private_name }
output "private_subnet_cidrs" { value = module.vpc.private_subnet_cidrs }
output "public_subnet_cidrs"  { value = module.vpc.public_subnet_cidrs }
output "bastion_public_ip"    { value = module.vpc.bastion_public_ip }
output "ssh_private_key_path" { value = module.vpc.ssh_private_key_path }
```

```bash
cd ~/infra/02-vpc
terraform init
terraform apply -var="hcloud_token=YOUR-HETZNER-TOKEN"
```

---

## Step 3: Deploy K3s Cluster

Create `~/infra/03-k3s/main.tf`:

```hcl
# ~/infra/03-k3s/main.tf

terraform {
  backend "s3" {
    bucket         = "my-hetzner-tfstate"
    key            = "hetzner-k3s/terraform.tfstate"
    region         = "eu-central-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}

provider "hcloud" {
  token = var.hcloud_token
}

variable "hcloud_token" {
  type      = string
  sensitive = true
}

# ── Read VPC state from Step 2 ──
data "terraform_remote_state" "vpc" {
  backend = "s3"
  config = {
    bucket = "my-hetzner-tfstate"                      # Same bucket
    key    = "hetzner-vpc/terraform.tfstate"            # Same key as Step 2
    region = "eu-central-1"
  }
}

module "k3s" {
  source = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//02-NETWORK-MODULE/modules/hetzner-k3s?ref=v1.0.0"

  hcloud_token = var.hcloud_token

  # Pass VPC outputs → K3s inputs
  network_id            = data.terraform_remote_state.vpc.outputs.network_id
  network_name          = data.terraform_remote_state.vpc.outputs.network_name
  ssh_key_id            = data.terraform_remote_state.vpc.outputs.ssh_key_id
  ssh_key_name          = data.terraform_remote_state.vpc.outputs.ssh_key_name
  firewall_private_id   = data.terraform_remote_state.vpc.outputs.firewall_private_id
  firewall_private_name = data.terraform_remote_state.vpc.outputs.firewall_private_name
  private_subnet_cidrs  = data.terraform_remote_state.vpc.outputs.private_subnet_cidrs
  public_subnet_cidrs   = data.terraform_remote_state.vpc.outputs.public_subnet_cidrs
  bastion_public_ip     = data.terraform_remote_state.vpc.outputs.bastion_public_ip
  ssh_private_key_path  = data.terraform_remote_state.vpc.outputs.ssh_private_key_path

  # Cluster settings (all have defaults — override what you need)
  cluster_name         = "prod-k3s"
  location             = "fsn1"
  k3s_version          = "v1.29.3+k3s1"

  # Control Plane: 3 nodes (must be odd for etcd quorum)
  k3s_server_count     = 3
  k3s_server_type      = "cx32"

  # App Workers: 2 initially, autoscales 1–10
  app_worker_count     = 2
  app_worker_min       = 1
  app_worker_max       = 10
  app_worker_server_type = "cx32"

  # Ops Workers: 2 initially, autoscales 0–6 (tainted — only monitoring/logging runs here)
  ops_worker_count     = 2
  ops_worker_min       = 0
  ops_worker_max       = 6
  ops_worker_server_type = "cx22"

  enable_autoscaler    = true
}

output "kubeconfig_command" { value = module.k3s.kubeconfig_command }
output "load_balancer_ip"   { value = module.k3s.load_balancer_ipv4 }
```

```bash
cd ~/infra/03-k3s
terraform init
terraform apply -var="hcloud_token=YOUR-HETZNER-TOKEN"

# Get kubeconfig
eval "$(terraform output -raw kubeconfig_command)" > kubeconfig.yaml
export KUBECONFIG=$(pwd)/kubeconfig.yaml

# Verify
kubectl get nodes
# You should see 7 nodes: 3 servers + 2 app-workers + 2 ops-workers
```

---

## Step 4: Install cert-manager

Create `~/infra/04-cert-manager/main.tf`:

```hcl
# ~/infra/04-cert-manager/main.tf

terraform {
  backend "s3" {
    bucket         = "my-hetzner-tfstate"
    key            = "hetzner-cert-manager/terraform.tfstate"
    region         = "eu-central-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}

provider "helm" {
  kubernetes {
    config_path = "~/infra/03-k3s/kubeconfig.yaml"    # Path to kubeconfig from Step 3
  }
}

provider "kubernetes" {
  config_path = "~/infra/03-k3s/kubeconfig.yaml"
}

module "cert_manager" {
  source = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//03-CERT-MANAGER-MODULE/modules/cert-manager?ref=v1.0.0"

  letsencrypt_email = "admin@example.com"              # CHANGE — your real email

  # Optional overrides (all have defaults):
  # chart_version        = "v1.14.4"
  # namespace            = "cert-manager"
  # replica_count        = 2
  # create_cluster_issuer = true
  # default_issuer       = "letsencrypt-prod"
}
```

```bash
cd ~/infra/04-cert-manager
terraform init
terraform apply
```

---

## Step 5: Install Storage (CSI + Longhorn)

Create `~/infra/05-storage/main.tf`:

```hcl
# ~/infra/05-storage/main.tf

terraform {
  backend "s3" {
    bucket         = "my-hetzner-tfstate"
    key            = "hetzner-storage/terraform.tfstate"
    region         = "eu-central-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}

provider "helm" {
  kubernetes {
    config_path = "~/infra/03-k3s/kubeconfig.yaml"
  }
}

provider "kubernetes" {
  config_path = "~/infra/03-k3s/kubeconfig.yaml"
}

variable "hcloud_token" {
  type      = string
  sensitive = true
}

module "storage" {
  source = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//04-STORAGE-MODULE/modules/persistent-storage?ref=v1.0.0"

  hcloud_token           = var.hcloud_token
  default_storage_class  = "longhorn"

  # Optional overrides:
  # enable_hetzner_csi     = true
  # enable_longhorn        = true
  # longhorn_replica_count = 3
  # hetzner_csi_version    = "2.6.0"
  # longhorn_version       = "1.6.1"
}
```

```bash
cd ~/infra/05-storage
terraform init
terraform apply -var="hcloud_token=YOUR-HETZNER-TOKEN"
```

---

## Step 6: Install Monitoring (Prometheus + Grafana)

Create `~/infra/06-monitoring/main.tf`:

```hcl
# ~/infra/06-monitoring/main.tf

terraform {
  backend "s3" {
    bucket         = "my-hetzner-tfstate"
    key            = "hetzner-monitoring/terraform.tfstate"
    region         = "eu-central-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}

provider "helm" {
  kubernetes {
    config_path = "~/infra/03-k3s/kubeconfig.yaml"
  }
}

module "monitoring" {
  source = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//05-MONITORING-MODULE/modules/kube-prometheus?ref=v1.0.0"

  grafana_admin_password  = "SuperSecure123!"            # CHANGE
  schedule_on_ops_workers = true                         # Runs on ops-worker nodes only
  storage_class_name      = "longhorn"                   # Must match storage module

  # Optional overrides:
  # chart_version          = "57.2.0"
  # namespace              = "monitoring"
  # prometheus_retention   = "30d"
  # prometheus_storage_size = "50Gi"
  # prometheus_replicas    = 1
  # alertmanager_enabled   = true
  # grafana_ingress_enabled = false
  # grafana_ingress_host   = "grafana.example.com"
}
```

```bash
cd ~/infra/06-monitoring
terraform init
terraform apply

# Open Grafana
kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80
# Browser → http://localhost:3000  (admin / SuperSecure123!)
```

---

## Summary: The Source Lines

This is all you need to remember — each module is one `source` line from your GitHub repo:

```hcl
# Backend
module "backend" {
  source = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//01-TERRAFORM-BACKEND-MODULE/modules/s3-backend?ref=v1.0.0"
}

# VPC
module "vpc" {
  source = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//02-NETWORK-MODULE/modules/hetzner-vpc?ref=v1.0.0"
}

# K3s Cluster
module "k3s" {
  source = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//02-NETWORK-MODULE/modules/hetzner-k3s?ref=v1.0.0"
}

# cert-manager
module "cert_manager" {
  source = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//03-CERT-MANAGER-MODULE/modules/cert-manager?ref=v1.0.0"
}

# Storage
module "storage" {
  source = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//04-STORAGE-MODULE/modules/persistent-storage?ref=v1.0.0"
}

# Monitoring
module "monitoring" {
  source = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//05-MONITORING-MODULE/modules/kube-prometheus?ref=v1.0.0"
}
```

---

## SSH Access

All K3s nodes are private. Use bastion as jump host:

```bash
# Get bastion IP and SSH key
cd ~/infra/02-vpc
BASTION=$(terraform output -raw bastion_public_ip)
KEY=$(terraform output -raw ssh_private_key_path)

# Jump to any K3s node through bastion
ssh -J root@$BASTION -i $KEY root@10.0.101.10
```

---

## Destroy (reverse order)

```bash
cd ~/infra/06-monitoring && terraform destroy
cd ~/infra/05-storage    && terraform destroy -var="hcloud_token=TOKEN"
cd ~/infra/04-cert-manager && terraform destroy
cd ~/infra/03-k3s        && terraform destroy -var="hcloud_token=TOKEN"
cd ~/infra/02-vpc        && terraform destroy -var="hcloud_token=TOKEN"
cd ~/infra/01-backend    && terraform destroy    # Only if removing everything
```

---

## Cost Estimate

| Resource | Count | ~Cost |
|----------|-------|-------|
| NAT Gateways (cx22) | 2 | ~€8 |
| Bastion (cx22) | 1 | ~€4 |
| K3s Servers (cx32) | 3 | ~€36 |
| App Workers (cx32) | 2 | ~€24 |
| Ops Workers (cx22) | 2 | ~€8 |
| Load Balancer (lb11) | 1 | ~€6 |
| **Total** | | **~€86/mo** |
