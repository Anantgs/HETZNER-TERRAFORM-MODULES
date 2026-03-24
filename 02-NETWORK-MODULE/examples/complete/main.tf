# ──────────────────────────────────────────────
# Complete Example — Hetzner K3s Private Cluster
# ──────────────────────────────────────────────
# Two independent modules wired together:
#   1. VPC  — network, subnets, NAT gateways, bastion, firewalls
#   2. K3s  — control plane, worker pools, LB, autoscaler
# ──────────────────────────────────────────────

# ══════════════════════════════════════════════
# VPC MODULE — network infrastructure
# ══════════════════════════════════════════════
module "vpc" {
  source = "../../modules/hetzner-vpc"

  hcloud_token = var.hcloud_token
  environment  = var.environment
  name         = var.cluster_name
  location     = var.location
  network_zone = var.network_zone

  # Network
  network_cidr    = var.network_cidr
  public_subnets  = var.public_subnets
  private_subnets = var.private_subnets

  # NAT Gateways
  nat_gateway_server_type = var.nat_gateway_server_type
  nat_gateway_count       = var.nat_gateway_count
  nat_gateway_ips         = var.nat_gateway_ips

  # Bastion
  enable_bastion      = var.enable_bastion
  bastion_server_type = var.bastion_server_type

  # SSH
  ssh_public_key_path  = var.ssh_public_key_path
  ssh_private_key_path = var.ssh_private_key_path

  # Firewall
  allowed_ssh_ips = var.allowed_ssh_ips

  # Labels
  labels = var.labels
}

# ══════════════════════════════════════════════
# K3s MODULE — Kubernetes cluster
# Wire VPC outputs → K3s inputs
# ══════════════════════════════════════════════
module "k3s" {
  source = "../../modules/hetzner-k3s"

  # General
  hcloud_token = var.hcloud_token
  environment  = var.environment
  cluster_name = var.cluster_name
  location     = var.location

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

  # K3s Control Plane
  k3s_version      = var.k3s_version
  k3s_server_count = var.k3s_server_count
  k3s_server_type  = var.k3s_server_type
  k3s_server_image = var.k3s_server_image

  # App Workers
  app_worker_count       = var.app_worker_count
  app_worker_min         = var.app_worker_min
  app_worker_max         = var.app_worker_max
  app_worker_server_type = var.app_worker_server_type

  # Ops Workers
  ops_worker_count       = var.ops_worker_count
  ops_worker_min         = var.ops_worker_min
  ops_worker_max         = var.ops_worker_max
  ops_worker_server_type = var.ops_worker_server_type

  # Autoscaler
  enable_autoscaler = var.enable_autoscaler

  # Firewall
  allowed_k8s_api_ips = var.allowed_k8s_api_ips

  # Labels
  labels = var.labels
}
