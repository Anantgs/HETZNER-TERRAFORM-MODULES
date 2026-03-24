# ──────────────────────────────────────────────
# VPC Module Outputs
# ──────────────────────────────────────────────
output "network_id" {
  description = "Hetzner network (VPC) ID"
  value       = module.vpc.network_id
}

output "network_cidr" {
  description = "Network CIDR"
  value       = module.vpc.network_cidr
}

output "nat_gateway_public_ips" {
  description = "NAT gateway public IPs"
  value       = module.vpc.nat_gateway_public_ips
}

output "bastion_public_ip" {
  description = "Bastion host public IP"
  value       = module.vpc.bastion_public_ip
}

output "ssh_private_key_path" {
  description = "Path to SSH private key"
  value       = module.vpc.ssh_private_key_path
}

# ──────────────────────────────────────────────
# K3s Module Outputs
# ──────────────────────────────────────────────
output "k3s_server_private_ips" {
  description = "Control plane private IPs"
  value       = module.k3s.k3s_server_private_ips
}

output "app_worker_private_ips" {
  description = "App worker node private IPs"
  value       = module.k3s.app_worker_private_ips
}

output "ops_worker_private_ips" {
  description = "Ops worker node private IPs"
  value       = module.k3s.ops_worker_private_ips
}

output "load_balancer_ipv4" {
  description = "Load balancer public IPv4"
  value       = module.k3s.load_balancer_ipv4
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig via bastion"
  value       = module.k3s.kubeconfig_command
}

output "ssh_to_server_command" {
  description = "SSH jump command to first K3s server"
  value       = module.k3s.ssh_to_server_command
}

output "k3s_token" {
  description = "K3s cluster token"
  value       = module.k3s.k3s_token
  sensitive   = true
}

output "autoscaler_manifest_path" {
  description = "Path to the generated autoscaler YAML"
  value       = module.k3s.autoscaler_manifest_path
}

output "autoscaler_deploy_command" {
  description = "Command to deploy the cluster autoscaler"
  value       = module.k3s.autoscaler_deploy_command
}
