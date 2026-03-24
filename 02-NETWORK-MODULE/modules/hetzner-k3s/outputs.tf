# ──────────────────────────────────────────────
# K3s Servers (Control Plane)
# ──────────────────────────────────────────────
output "k3s_server_ids" {
  description = "Server IDs of the K3s control plane nodes"
  value       = hcloud_server.k3s_server[*].id
}

output "k3s_server_private_ips" {
  description = "Private IPs of the K3s server nodes (no public IPs in EKS-style deployment)"
  value       = [for i in range(var.k3s_server_count) : cidrhost(var.private_subnet_cidrs[i % length(var.private_subnet_cidrs)], i + 10)]
}

# ──────────────────────────────────────────────
# App Workers
# ──────────────────────────────────────────────
output "app_worker_ids" {
  description = "Server IDs of the app worker nodes"
  value       = hcloud_server.app_worker[*].id
}

output "app_worker_private_ips" {
  description = "Private IPs of the app worker nodes"
  value       = [for i in range(var.app_worker_count) : cidrhost(var.private_subnet_cidrs[i % length(var.private_subnet_cidrs)], i + 20)]
}

# ──────────────────────────────────────────────
# Ops Workers
# ──────────────────────────────────────────────
output "ops_worker_ids" {
  description = "Server IDs of the ops worker nodes"
  value       = hcloud_server.ops_worker[*].id
}

output "ops_worker_private_ips" {
  description = "Private IPs of the ops worker nodes"
  value       = [for i in range(var.ops_worker_count) : cidrhost(var.private_subnet_cidrs[i % length(var.private_subnet_cidrs)], i + 50)]
}

# ──────────────────────────────────────────────
# Autoscaler
# ──────────────────────────────────────────────
output "autoscaler_manifest_path" {
  description = "Path to the generated cluster autoscaler YAML manifest"
  value       = var.enable_autoscaler ? local_file.autoscaler_manifest[0].filename : null
}

output "autoscaler_deploy_command" {
  description = "Command to deploy the cluster autoscaler after kubectl is configured"
  value       = var.enable_autoscaler ? "kubectl apply -f ${local_file.autoscaler_manifest[0].filename}" : "Autoscaler is disabled"
}

# ──────────────────────────────────────────────
# Load Balancer
# ──────────────────────────────────────────────
output "load_balancer_id" {
  description = "ID of the K3s API load balancer"
  value       = hcloud_load_balancer.k3s_api.id
}

output "load_balancer_ipv4" {
  description = "Public IPv4 of the K3s API load balancer"
  value       = hcloud_load_balancer.k3s_api.ipv4
}

output "load_balancer_ipv6" {
  description = "Public IPv6 of the K3s API load balancer"
  value       = hcloud_load_balancer.k3s_api.ipv6
}

# ──────────────────────────────────────────────
# K3s Cluster Access
# ──────────────────────────────────────────────
output "kubeconfig_command" {
  description = "Command to fetch the kubeconfig via bastion SSH jump"
  value       = var.bastion_public_ip != null ? "ssh -o ProxyJump=root@${var.bastion_public_ip} -i ${var.ssh_private_key_path} root@${cidrhost(var.private_subnet_cidrs[0], 10)} 'cat /etc/rancher/k3s/k3s.yaml' | sed 's/127.0.0.1/${try(hcloud_load_balancer.k3s_api.ipv4, "LB_IP")}/g'" : "No bastion host. Use VPN or direct network access to reach ${cidrhost(var.private_subnet_cidrs[0], 10)}"
}

output "ssh_to_server_command" {
  description = "SSH command to connect to the first K3s server via bastion jump"
  value       = var.bastion_public_ip != null ? "ssh -J root@${var.bastion_public_ip} -i ${var.ssh_private_key_path} root@${cidrhost(var.private_subnet_cidrs[0], 10)}" : null
}

output "k3s_token" {
  description = "K3s cluster token (sensitive)"
  value       = local.k3s_token
  sensitive   = true
}
