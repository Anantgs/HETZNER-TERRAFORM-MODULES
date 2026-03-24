# ──────────────────────────────────────────────
# K3s Example — Reads VPC State from S3
# ──────────────────────────────────────────────
# The VPC must be deployed first (examples/vpc/).
# Its state in S3 is consumed here via
# terraform_remote_state data source.
# ──────────────────────────────────────────────

# ══════════════════════════════════════════════
# DATA SOURCE — Read VPC state from S3 backend
# ══════════════════════════════════════════════
data "terraform_remote_state" "vpc" {
  backend = "s3"

  config = {
    bucket = var.vpc_state_bucket
    key    = var.vpc_state_key
    region = var.vpc_state_region
  }
}

# ══════════════════════════════════════════════
# K3s MODULE — wire VPC remote state outputs
# ══════════════════════════════════════════════
module "k3s" {
  source = "../../modules/hetzner-k3s"

  # General
  hcloud_token = var.hcloud_token
  environment  = var.environment
  cluster_name = var.cluster_name
  location     = data.terraform_remote_state.vpc.outputs.location

  # VPC remote state → K3s inputs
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
