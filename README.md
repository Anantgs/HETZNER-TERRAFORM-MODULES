# Hetzner K3s Infrastructure — Complete Setup Guide

This repo contains Terraform modules to deploy a production K3s Kubernetes cluster on Hetzner Cloud.

---

## What's Inside

```
AWS-MODULES/
├── 01-TERRAFORM-BACKEND-MODULE/   → S3 bucket + DynamoDB for Terraform state
├── 02-NETWORK-MODULE/             → VPC, subnets, NAT, bastion, K3s cluster
├── 03-CERT-MANAGER-MODULE/        → TLS certificates (Let's Encrypt)
├── 04-STORAGE-MODULE/             → Persistent volumes (Hetzner CSI + Longhorn)
├── 05-MONITORING-MODULE/          → Prometheus + Grafana
└── README.md                      → This file
```

---

## Part 1: Push to Git

### 1.1 Create a GitHub repo

Go to https://github.com/new and create a new repo called `AWS-MODULES` (private recommended).

Do NOT initialize with README (we already have one).

### 1.2 Push the code

Open terminal and run:

```bash
cd /Users/govinsar/Desktop/AWS-MODULES

# Connect to your GitHub repo (replace with your actual URL)
git remote add origin git@github.com:YOUR-USERNAME/AWS-MODULES.git

# Push
git push -u origin main
```

### 1.3 Create a version tag

```bash
git tag v1.0.0
git push --tags
```

Now your code is on GitHub at `v1.0.0`. You can reference any module from anywhere.

---

## Part 2: Run the Modules (in order)

You must deploy them in this exact order. Each module depends on the one before it.

---

### Module 1: Terraform Backend

**What:** Creates an S3 bucket and DynamoDB table so all other modules can safely store their state.

**Where to run:** On your local machine. Needs AWS credentials configured (`aws configure`).

```bash
# Go to the module
cd 01-TERRAFORM-BACKEND-MODULE/examples

# Open main.tf and change these values:
#   bucket_name         = "YOUR-UNIQUE-BUCKET-NAME"
#   dynamodb_table_name = "terraform-locks"

# Run
terraform init
terraform apply
```

**When it finishes:** Write down your bucket name. You'll need it in every module after this.

---

### Module 2a: VPC (Network)

**What:** Creates the Hetzner Cloud private network — VPC, 3 public subnets, 3 private subnets, 2 NAT gateways (HA), bastion host, firewalls, SSH key.

```bash
# Go to the module
cd 02-NETWORK-MODULE/examples/vpc

# Open versions.tf and set YOUR bucket name:
#   backend "s3" {
#     bucket         = "YOUR-UNIQUE-BUCKET-NAME"
#     key            = "hetzner-vpc/terraform.tfstate"
#     region         = "eu-central-1"
#     dynamodb_table = "terraform-locks"
#     encrypt        = true
#   }

# Create your variables file
cp terraform.tfvars.example terraform.tfvars

# Open terraform.tfvars and set:
#   hcloud_token = "your-hetzner-api-token"
#   allowed_ssh_ips = ["YOUR.IP.ADDRESS/32"]

# Run
terraform init
terraform apply
```

**When it finishes:** Your VPC is ready. The state is stored in S3.

---

### Module 2b: K3s Cluster

**What:** Deploys 3 control plane nodes, 2 app workers, 2 ops workers, and a load balancer — all inside the VPC from step 2a. Reads VPC state from S3 automatically.

```bash
# Go to the module
cd 02-NETWORK-MODULE/examples/k3s

# Open versions.tf and set YOUR bucket name (same as 2a)

# Create your variables file
cp terraform.tfvars.example terraform.tfvars

# Open terraform.tfvars and set:
#   hcloud_token     = "your-hetzner-api-token"
#   vpc_state_bucket = "YOUR-UNIQUE-BUCKET-NAME"
#   vpc_state_key    = "hetzner-vpc/terraform.tfstate"
#   vpc_state_region = "eu-central-1"

# Run
terraform init
terraform apply
```

**When it finishes:** Your K3s cluster is running.

---

### Get Your Kubeconfig

After module 2b, run:

```bash
# Still in 02-NETWORK-MODULE/examples/k3s
eval "$(terraform output -raw kubeconfig_command)" > kubeconfig.yaml
export KUBECONFIG=$(pwd)/kubeconfig.yaml

# Test it
kubectl get nodes
```

You should see 3 servers + 2 app workers + 2 ops workers = **7 nodes**.

---

### Module 3: cert-manager (TLS Certificates)

**What:** Installs cert-manager so your apps get automatic HTTPS certificates from Let's Encrypt.

**Requires:** kubeconfig from step 2b.

Create a new Terraform config (e.g. `03-deploy/main.tf`):

```hcl
terraform {
  required_version = ">= 1.5.0"
  backend "s3" {
    bucket         = "YOUR-UNIQUE-BUCKET-NAME"
    key            = "hetzner-cert-manager/terraform.tfstate"
    region         = "eu-central-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}

provider "helm" {
  kubernetes {
    config_path = "/path/to/kubeconfig.yaml"
  }
}

provider "kubernetes" {
  config_path = "/path/to/kubeconfig.yaml"
}

module "cert_manager" {
  source            = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//03-CERT-MANAGER-MODULE/modules/cert-manager?ref=v1.0.0"
  letsencrypt_email = "your-email@example.com"
}
```

```bash
terraform init
terraform apply
```

---

### Module 4: Persistent Storage

**What:** Installs Hetzner CSI driver (block volumes) and Longhorn (replicated storage) so your pods can use PersistentVolumeClaims.

Create a new config (e.g. `04-deploy/main.tf`):

```hcl
terraform {
  required_version = ">= 1.5.0"
  backend "s3" {
    bucket         = "YOUR-UNIQUE-BUCKET-NAME"
    key            = "hetzner-storage/terraform.tfstate"
    region         = "eu-central-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}

provider "helm" {
  kubernetes {
    config_path = "/path/to/kubeconfig.yaml"
  }
}

provider "kubernetes" {
  config_path = "/path/to/kubeconfig.yaml"
}

module "storage" {
  source                 = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//04-STORAGE-MODULE/modules/persistent-storage?ref=v1.0.0"
  hcloud_token           = "your-hetzner-api-token"
  default_storage_class  = "longhorn"
  longhorn_replica_count = 3
}
```

```bash
terraform init
terraform apply
```

---

### Module 5: Monitoring

**What:** Installs Prometheus + Grafana + AlertManager on the ops worker nodes.

Create a new config (e.g. `05-deploy/main.tf`):

```hcl
terraform {
  required_version = ">= 1.5.0"
  backend "s3" {
    bucket         = "YOUR-UNIQUE-BUCKET-NAME"
    key            = "hetzner-monitoring/terraform.tfstate"
    region         = "eu-central-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}

provider "helm" {
  kubernetes {
    config_path = "/path/to/kubeconfig.yaml"
  }
}

module "monitoring" {
  source                  = "git::https://github.com/YOUR-USERNAME/AWS-MODULES.git//05-MONITORING-MODULE/modules/kube-prometheus?ref=v1.0.0"
  grafana_admin_password  = "your-secure-password"
  schedule_on_ops_workers = true
}
```

```bash
terraform init
terraform apply
```

**Access Grafana:**

```bash
kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80
# Open http://localhost:3000
# Login: admin / your-secure-password
```

---

## Part 3: SSH into Nodes

All K3s nodes are private (no public IP). Use the bastion as a jump host:

```bash
# Get bastion IP
cd 02-NETWORK-MODULE/examples/vpc
BASTION=$(terraform output -raw bastion_public_ip)
KEY=$(terraform output -raw ssh_private_key_path)

# SSH to bastion
ssh -i $KEY root@$BASTION

# SSH directly to a K3s server (jump through bastion)
ssh -J root@$BASTION -i $KEY root@10.0.101.10
```

---

## Part 4: Destroy Everything (reverse order)

If you need to tear down, destroy in **reverse** order:

```bash
# 5. Monitoring
cd 05-deploy && terraform destroy

# 4. Storage
cd 04-deploy && terraform destroy

# 3. cert-manager
cd 03-deploy && terraform destroy

# 2b. K3s cluster
cd 02-NETWORK-MODULE/examples/k3s && terraform destroy

# 2a. VPC
cd 02-NETWORK-MODULE/examples/vpc && terraform destroy

# 1. Backend (only if removing everything permanently)
cd 01-TERRAFORM-BACKEND-MODULE/examples && terraform destroy
```

---

## Quick Reference

| What | Command |
|------|---------|
| Get kubeconfig | `eval "$(terraform output -raw kubeconfig_command)" > kubeconfig.yaml` |
| List nodes | `kubectl get nodes` |
| SSH to server | `ssh -J root@BASTION -i KEY root@10.0.101.10` |
| Open Grafana | `kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80` |
| Check pods | `kubectl get pods -A` |

## Monthly Cost Estimate

| Resource | Count | ~Cost |
|----------|-------|-------|
| NAT Gateways (cx22) | 2 | ~€8 |
| Bastion (cx22) | 1 | ~€4 |
| K3s Servers (cx32) | 3 | ~€36 |
| App Workers (cx32) | 2 | ~€24 |
| Ops Workers (cx22) | 2 | ~€8 |
| Load Balancer (lb11) | 1 | ~€6 |
| **Total** | | **~€86/mo** |
