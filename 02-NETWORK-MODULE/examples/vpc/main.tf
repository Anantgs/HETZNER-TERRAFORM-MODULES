# ──────────────────────────────────────────────
# VPC Example — Standalone VPC Deployment
# ──────────────────────────────────────────────
# Deploys network infrastructure only.
# State is stored in S3 and consumed by the K3s
# deployment via terraform_remote_state data source.
# ──────────────────────────────────────────────

module "vpc" {
  source = "../../modules/hetzner-vpc"

  hcloud_token = var.hcloud_token
  environment  = var.environment
  name         = var.name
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
