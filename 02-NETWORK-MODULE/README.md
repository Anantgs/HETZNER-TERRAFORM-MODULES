# Hetzner Cloud Modules — VPC + K3s Cluster (EKS-Style Private Architecture)

Reusable Terraform modules that provision a complete networking and K3s Kubernetes cluster infrastructure on Hetzner Cloud with a fully private architecture — similar to AWS EKS private clusters.

**Two independent modules** for separation of concerns:
- **hetzner-vpc** — network, subnets, NAT gateways, bastion, firewalls, SSH keys
- **hetzner-k3s** — K3s control plane, worker pools, load balancer, autoscaler

## Module Structure

```
NETWORK-MODULE/
├── modules/
│   ├── hetzner-vpc/           ← VPC / networking module
│   │   ├── network.tf
│   │   ├── nat-gateway.tf
│   │   ├── bastion.tf
│   │   ├── firewall.tf
│   │   ├── ssh.tf
│   │   ├── locals.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   ├── versions.tf
│   │   └── templates/
│   │       └── nat-gateway.yaml.tpl
│   └── hetzner-k3s/           ← K3s cluster module (consumes VPC outputs)
│       ├── k3s-server.tf
│       ├── k3s-agent.tf
│       ├── load-balancer.tf
│       ├── autoscaler.tf
│       ├── locals.tf
│       ├── variables.tf
│       ├── outputs.tf
│       ├── versions.tf
│       └── templates/
│           ├── k3s-server.yaml.tpl
│           └── k3s-agent.yaml.tpl
├── examples/
│   └── complete/              ← Full working example (wires both modules)
│       ├── main.tf
│       ├── variables.tf
│       ├── outputs.tf
│       ├── versions.tf
│       └── terraform.tfvars.example
├── docs/
│   ├── architecture.md
│   └── connecting-to-cluster.md
├── how-to-connect.md
└── README.md
```

## Quick Start

```hcl
# 1. VPC module — network infrastructure
module "vpc" {
  source = "../../modules/hetzner-vpc"

  hcloud_token = var.hcloud_token
  name         = "k3s-cluster"
  environment  = "prod"
  location     = "fsn1"

  enable_bastion  = true
  allowed_ssh_ips = ["YOUR.IP/32"]
}

# 2. K3s module — wire VPC outputs as inputs
module "k3s" {
  source = "../../modules/hetzner-k3s"

  hcloud_token = var.hcloud_token
  cluster_name = "k3s-cluster"
  environment  = "prod"
  location     = "fsn1"

  # VPC outputs → K3s inputs
  network_id            = module.vpc.network_id
  network_name          = module.vpc.network_name
  ssh_key_id            = module.vpc.ssh_key_id
  ssh_key_name          = module.vpc.ssh_key_name
  firewall_private_id   = module.vpc.firewall_private_id
  firewall_private_name = module.vpc.firewall_private_name
  private_subnet_cidrs  = module.vpc.private_subnet_cidrs
  public_subnet_cidrs   = module.vpc.public_subnet_cidrs
  bastion_public_ip     = module.vpc.bastion_public_ip
  ssh_private_key_path  = module.vpc.ssh_private_key_path

  # K3s sizing
  k3s_server_count       = 3
  app_worker_count       = 2
  app_worker_min         = 1
  app_worker_max         = 10
  ops_worker_count       = 2
  ops_worker_min         = 0
  ops_worker_max         = 6
  enable_autoscaler      = true
}
```

### From a Git repository

```hcl
module "vpc" {
  source = "git::https://github.com/your-org/AWS-MODULES.git//02-NETWORK-MODULE/modules/hetzner-vpc?ref=v1.0.0"
  # ...
}

module "k3s" {
  source = "git::https://github.com/your-org/AWS-MODULES.git//02-NETWORK-MODULE/modules/hetzner-k3s?ref=v1.0.0"
  # ... wire VPC outputs as shown above
}
```

### Using module outputs

```hcl
# Kubeconfig command
output "kubeconfig_command" {
  value = module.k3s.kubeconfig_command
}

# DNS record pointing to LB
resource "cloudflare_record" "k8s_api" {
  zone_id = var.cloudflare_zone_id
  name    = "k8s"
  type    = "A"
  value   = module.k3s.load_balancer_ipv4
}

# Share VPC with another module (e.g. database)
module "database" {
  source     = "./modules/database"
  network_id = module.vpc.network_id
}
```

## Architecture

```
                          ┌──────────── Internet ────────────┐
                          │                                  │
                          ▼                                  ▼
┌──────────────────────────────────────────────────────────────────┐
│                    Hetzner Cloud Network (VPC)                   │
│                        10.0.0.0/16                               │
│                                                                  │
│  ┌─────────────── Public Subnets (edge only) ──────────────┐     │
│  │  Only NAT GWs + Bastion have public IPs                 │     │
│  │                                                         │     │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  │     │
│  │  │ public-1     │  │ public-2     │  │ public-3     │  │     │
│  │  │ 10.0.1.0/24  │  │ 10.0.2.0/24  │  │ 10.0.3.0/24  │  │     │
│  │  │              │  │              │  │              │  │     │
│  │  │ NAT-GW-1 ☁  │  │ NAT-GW-2 ☁  │  │              │  │     │
│  │  │ Bastion  ☁  │  │              │  │              │  │     │
│  │  └──────────────┘  └──────────────┘  └──────────────┘  │     │
│  └─────────────────────────────────────────────────────────┘     │
│                          │                                       │
│                    ┌─────┴─────┐                                 │
│                    │    LB ☁  │  ← Port 6443, 80, 443          │
│                    │  (Public) │    only public entry point      │
│                    └─────┬─────┘    for K8s API + apps           │
│                          │                                       │
│  ┌───────────── Private Subnets (ALL K3s nodes) ───────────┐     │
│  │         No public IPs — outbound via NAT only           │     │
│  │                                                         │     │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  │     │
│  │  │ private-1    │  │ private-2    │  │ private-3    │  │     │
│  │  │ 10.0.101.0/24│  │ 10.0.102.0/24│  │ 10.0.103.0/24│  │     │
│  │  │              │  │              │  │              │  │     │
│  │  │ Server 1     │  │ Server 2     │  │ Server 3     │  │     │
│  │  │ App Worker 1 │  │ App Worker 2 │  │ Ops Worker 1 │  │     │
│  │  └──────────────┘  └──────────────┘  └──────────────┘  │     │
│  └─────────────────────────────────────────────────────────┘     │
└──────────────────────────────────────────────────────────────────┘

☁ = has public IP
```

## EKS-Style Design

| Principle | Implementation |
|-----------|----------------|
| **Control plane is private** | K3s servers have no public IPs, accessed via Load Balancer |
| **Workers are private** | K3s agents have no public IPs, outbound via NAT |
| **API exposed via LB only** | Hetzner LB (ports 6443, 80, 443) is the only public entry point |
| **SSH via bastion jump** | Bastion host in public subnet for `ssh -J` (ProxyJump) access |
| **Outbound via NAT** | 2 HA NAT gateways with keepalived VRRP failover |

## Worker Pools

| Pool | Role | Scaling | Taint |
|------|------|---------|-------|
| **app-worker** | Application workloads | 1–10 (autoscaled) | None |
| **ops-worker** | Monitoring, logging, CI/CD | 0–6 (autoscaled) | `ops-only=true:NoSchedule` |

## Module: hetzner-vpc

### Inputs

| Variable | Description | Default |
|----------|-------------|---------|
| `hcloud_token` | Hetzner Cloud API token | — (required) |
| `name` | Resource name prefix | `main` |
| `environment` | Environment name | `prod` |
| `location` | Datacenter location | `fsn1` |
| `network_zone` | Network zone | `eu-central` |
| `network_cidr` | Network CIDR | `10.0.0.0/16` |
| `public_subnets` | Public subnet definitions | 3 subnets |
| `private_subnets` | Private subnet definitions | 3 subnets |
| `nat_gateway_server_type` | NAT gateway server type | `cx22` |
| `nat_gateway_count` | Number of NAT gateways | `2` |
| `enable_bastion` | Deploy bastion host | `true` |
| `bastion_server_type` | Bastion server type | `cx22` |
| `ssh_public_key_path` | SSH public key (empty = auto-gen) | `""` |
| `allowed_ssh_ips` | CIDR blocks for SSH access | `["0.0.0.0/0"]` |

### Outputs

| Output | Description |
|--------|-------------|
| `network_id` | Hetzner network ID |
| `network_name` | Network name |
| `network_cidr` | Network CIDR block |
| `public_subnet_cidrs` | Public subnet CIDRs |
| `private_subnet_cidrs` | Private subnet CIDRs |
| `nat_gateway_public_ips` | NAT gateway public IPs |
| `bastion_public_ip` | Bastion host public IP |
| `ssh_key_id` / `ssh_key_name` | SSH key identifiers |
| `ssh_private_key_path` | Path to SSH private key |
| `firewall_private_id` / `firewall_private_name` | Private workloads firewall |

## Module: hetzner-k3s

### Inputs (from VPC)

| Variable | Source |
|----------|--------|
| `network_id` | `module.vpc.network_id` |
| `network_name` | `module.vpc.network_name` |
| `ssh_key_id` | `module.vpc.ssh_key_id` |
| `ssh_key_name` | `module.vpc.ssh_key_name` |
| `firewall_private_id` | `module.vpc.firewall_private_id` |
| `firewall_private_name` | `module.vpc.firewall_private_name` |
| `private_subnet_cidrs` | `module.vpc.private_subnet_cidrs` |
| `public_subnet_cidrs` | `module.vpc.public_subnet_cidrs` |
| `bastion_public_ip` | `module.vpc.bastion_public_ip` |
| `ssh_private_key_path` | `module.vpc.ssh_private_key_path` |

### Inputs (K3s-specific)

| Variable | Description | Default |
|----------|-------------|---------|
| `hcloud_token` | Hetzner API token (for autoscaler) | — (required) |
| `cluster_name` | Cluster name prefix | `k3s-cluster` |
| `k3s_version` | K3s version | `v1.29.3+k3s1` |
| `k3s_server_count` | Control plane nodes (must be odd) | `3` |
| `k3s_server_type` | Server node type | `cx32` |
| `app_worker_count` / `min` / `max` | App worker pool sizing | `2` / `1` / `10` |
| `ops_worker_count` / `min` / `max` | Ops worker pool sizing | `2` / `0` / `6` |
| `enable_autoscaler` | Deploy cluster autoscaler | `true` |
| `allowed_k8s_api_ips` | CIDR blocks for K8s API | `["0.0.0.0/0"]` |

### Outputs

| Output | Description |
|--------|-------------|
| `k3s_server_private_ips` | Control plane private IPs |
| `app_worker_private_ips` | App worker private IPs |
| `ops_worker_private_ips` | Ops worker private IPs |
| `load_balancer_ipv4` | Load balancer public IP |
| `kubeconfig_command` | Command to fetch kubeconfig via bastion |
| `ssh_to_server_command` | SSH jump command |
| `k3s_token` | Cluster token (sensitive) |
| `autoscaler_manifest_path` | Path to generated autoscaler YAML |

## Deploy (using the example)

```bash
cd examples/complete
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars — set hcloud_token at minimum

terraform init
terraform plan
terraform apply
```

## Retrieve Kubeconfig

```bash
eval "$(terraform output -raw kubeconfig_command)" > kubeconfig.yaml
export KUBECONFIG=$(pwd)/kubeconfig.yaml
kubectl get nodes
```

## SSH Access to Private Nodes

```bash
BASTION_IP=$(terraform output -raw bastion_public_ip)
# Jump directly to a K3s node
ssh -J root@$BASTION_IP -i <key> root@10.0.101.10
# Or use the provided command
terraform output -raw ssh_to_server_command
```

## NAT Gateway HA

Two NAT gateways with automatic failover:
1. **keepalived** VRRP on private network interface (`ens10`)
2. **Route failover** — BACKUP promotes to MASTER and updates Hetzner API route
3. **Placement group** — gateways on different physical hosts

```
NAT-GW-1 (MASTER, priority 101) ──── VRRP ──── NAT-GW-2 (BACKUP, priority 100)
     │                                               │
     └── route 0.0.0.0/0 → 10.0.1.1                 │
         On failure: NAT-GW-2 updates route → 10.0.2.1
```

## Estimated Costs (Monthly)

| Resource | Type | Count | ~Cost |
|----------|------|-------|-------|
| NAT Gateways | cx22 | 2 | ~€8 |
| Bastion Host | cx22 | 1 | ~€4 |
| K3s Servers | cx32 | 3 | ~€36 |
| App Workers | cx32 | 2 | ~€24 |
| Ops Workers | cx22 | 2 | ~€8 |
| Load Balancer | lb11 | 1 | ~€6 |
| **Total** | | | **~€86/mo** |

## Security Recommendations

1. **Restrict SSH access** — Set `allowed_ssh_ips` to your IP
2. **Restrict K8s API** — Set `allowed_k8s_api_ips` to your IP/VPN
3. **Use your own SSH key** — Set `ssh_public_key_path`
4. **Rotate the K3s token** — Token is auto-generated; rotate periodically
5. **Use project-scoped Hetzner API tokens**

## License

MIT
