# ──────────────────────────────────────────────
# General
# ──────────────────────────────────────────────
variable "hcloud_token" {
  description = "Hetzner Cloud API token (needed for NAT gateway failover script)"
  type        = string
  sensitive   = true
}

variable "environment" {
  description = "Environment name (e.g. dev, staging, prod)"
  type        = string
  default     = "prod"
}

variable "name" {
  description = "Name prefix for all VPC resources"
  type        = string
  default     = "main"
}

variable "location" {
  description = "Hetzner Cloud datacenter location (fsn1, nbg1, hel1, ash, hil)"
  type        = string
  default     = "fsn1"
}

variable "network_zone" {
  description = "Hetzner Cloud network zone (eu-central, us-east, us-west, ap-southeast)"
  type        = string
  default     = "eu-central"
}

# ──────────────────────────────────────────────
# Network
# ──────────────────────────────────────────────
variable "network_cidr" {
  description = "CIDR block for the Hetzner private network"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnets" {
  description = "Public subnet definitions (NAT gateways, bastion)"
  type = list(object({
    name = string
    cidr = string
  }))
  default = [
    { name = "public-1", cidr = "10.0.1.0/24" },
    { name = "public-2", cidr = "10.0.2.0/24" },
    { name = "public-3", cidr = "10.0.3.0/24" },
  ]
}

variable "private_subnets" {
  description = "Private subnet definitions (workloads, no public IPs)"
  type = list(object({
    name = string
    cidr = string
  }))
  default = [
    { name = "private-1", cidr = "10.0.101.0/24" },
    { name = "private-2", cidr = "10.0.102.0/24" },
    { name = "private-3", cidr = "10.0.103.0/24" },
  ]
}

# ──────────────────────────────────────────────
# NAT Gateway
# ──────────────────────────────────────────────
variable "nat_gateway_server_type" {
  description = "Hetzner server type for NAT gateways"
  type        = string
  default     = "cx22"
}

variable "nat_gateway_image" {
  description = "OS image for NAT gateway servers"
  type        = string
  default     = "ubuntu-24.04"
}

variable "nat_gateway_count" {
  description = "Number of NAT gateways (2 for HA)"
  type        = number
  default     = 2
}

variable "nat_gateway_ips" {
  description = "Private IPs for the NAT gateways"
  type        = list(string)
  default     = ["10.0.1.1", "10.0.2.1"]
}

variable "keepalived_password" {
  description = "Password for keepalived VRRP authentication (auto-generated if empty)"
  type        = string
  sensitive   = true
  default     = ""
}

# ──────────────────────────────────────────────
# Bastion Host
# ──────────────────────────────────────────────
variable "enable_bastion" {
  description = "Deploy a bastion (jump) host in a public subnet"
  type        = bool
  default     = true
}

variable "bastion_server_type" {
  description = "Hetzner server type for the bastion host"
  type        = string
  default     = "cx22"
}

variable "bastion_image" {
  description = "OS image for the bastion host"
  type        = string
  default     = "ubuntu-24.04"
}

# ──────────────────────────────────────────────
# SSH
# ──────────────────────────────────────────────
variable "ssh_public_key_path" {
  description = "Path to SSH public key file. Empty = auto-generate."
  type        = string
  default     = ""
}

variable "ssh_private_key_path" {
  description = "Path to SSH private key file. Only needed if ssh_public_key_path is set."
  type        = string
  default     = ""
}

# ──────────────────────────────────────────────
# Firewall
# ──────────────────────────────────────────────
variable "allowed_ssh_ips" {
  description = "CIDR blocks allowed to SSH into bastion/NAT gateways"
  type        = list(string)
  default     = ["0.0.0.0/0", "::/0"]
}

# ──────────────────────────────────────────────
# Labels
# ──────────────────────────────────────────────
variable "labels" {
  description = "Labels to apply to all resources"
  type        = map(string)
  default     = {}
}
