# ──────────────────────────────────────────────
# VPC Outputs — consumed by K3s via remote state
# ──────────────────────────────────────────────
output "network_id" {
  description = "Hetzner network (VPC) ID"
  value       = module.vpc.network_id
}

output "network_name" {
  description = "Network name"
  value       = module.vpc.network_name
}

output "network_cidr" {
  description = "Network CIDR"
  value       = module.vpc.network_cidr
}

output "public_subnet_cidrs" {
  description = "Public subnet CIDRs"
  value       = module.vpc.public_subnet_cidrs
}

output "private_subnet_cidrs" {
  description = "Private subnet CIDRs"
  value       = module.vpc.private_subnet_cidrs
}

output "nat_gateway_public_ips" {
  description = "NAT gateway public IPs"
  value       = module.vpc.nat_gateway_public_ips
}

output "bastion_public_ip" {
  description = "Bastion host public IP"
  value       = module.vpc.bastion_public_ip
}

output "ssh_key_id" {
  description = "Hetzner SSH key ID"
  value       = module.vpc.ssh_key_id
}

output "ssh_key_name" {
  description = "Hetzner SSH key name"
  value       = module.vpc.ssh_key_name
}

output "ssh_private_key_path" {
  description = "Path to SSH private key"
  value       = module.vpc.ssh_private_key_path
}

output "firewall_private_id" {
  description = "Private workloads firewall ID"
  value       = module.vpc.firewall_private_id
}

output "firewall_private_name" {
  description = "Private workloads firewall name"
  value       = module.vpc.firewall_private_name
}

output "location" {
  description = "Datacenter location"
  value       = module.vpc.location
}
