# ──────────────────────────────────────────────
# Network
# ──────────────────────────────────────────────
output "network_id" {
  description = "ID of the Hetzner Cloud network (VPC)"
  value       = hcloud_network.main.id
}

output "network_name" {
  description = "Name of the network"
  value       = hcloud_network.main.name
}

output "network_cidr" {
  description = "CIDR block of the network"
  value       = hcloud_network.main.ip_range
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = hcloud_network_subnet.public[*].id
}

output "public_subnet_cidrs" {
  description = "CIDR blocks of the public subnets"
  value       = [for s in var.public_subnets : s.cidr]
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = hcloud_network_subnet.private[*].id
}

output "private_subnet_cidrs" {
  description = "CIDR blocks of the private subnets"
  value       = [for s in var.private_subnets : s.cidr]
}

# ──────────────────────────────────────────────
# NAT Gateways
# ──────────────────────────────────────────────
output "nat_gateway_ids" {
  description = "Server IDs of the NAT gateways"
  value       = hcloud_server.nat_gateway[*].id
}

output "nat_gateway_public_ips" {
  description = "Public IPv4 addresses of the NAT gateways"
  value       = hcloud_server.nat_gateway[*].ipv4_address
}

output "nat_gateway_private_ips" {
  description = "Private IPs of the NAT gateways"
  value       = var.nat_gateway_ips
}

# ──────────────────────────────────────────────
# Bastion
# ──────────────────────────────────────────────
output "bastion_public_ip" {
  description = "Public IPv4 of the bastion host"
  value       = var.enable_bastion ? hcloud_server.bastion[0].ipv4_address : null
}

output "bastion_private_ip" {
  description = "Private IP of the bastion host"
  value       = var.enable_bastion ? cidrhost(var.public_subnets[0].cidr, 100) : null
}

# ──────────────────────────────────────────────
# SSH
# ──────────────────────────────────────────────
output "ssh_key_id" {
  description = "ID of the Hetzner SSH key"
  value       = hcloud_ssh_key.default.id
}

output "ssh_key_name" {
  description = "Name of the Hetzner SSH key"
  value       = hcloud_ssh_key.default.name
}

output "ssh_private_key_path" {
  description = "Path to the generated SSH private key (only if auto-generated)"
  value       = var.ssh_public_key_path == "" ? local_file.ssh_private_key[0].filename : var.ssh_private_key_path
}

# ──────────────────────────────────────────────
# Firewalls (for other modules to reference)
# ──────────────────────────────────────────────
output "firewall_private_id" {
  description = "ID of the private workloads firewall"
  value       = hcloud_firewall.private.id
}

output "firewall_private_name" {
  description = "Name of the private workloads firewall"
  value       = hcloud_firewall.private.name
}

output "firewall_nat_gateway_id" {
  description = "ID of the NAT gateway firewall"
  value       = hcloud_firewall.nat_gateway.id
}

output "firewall_bastion_id" {
  description = "ID of the bastion firewall"
  value       = hcloud_firewall.bastion.id
}

# ──────────────────────────────────────────────
# Convenience — pass-through for downstream modules
# ──────────────────────────────────────────────
output "location" {
  description = "Datacenter location"
  value       = var.location
}

output "network_zone" {
  description = "Network zone"
  value       = var.network_zone
}
