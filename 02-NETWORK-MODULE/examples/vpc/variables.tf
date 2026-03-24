variable "hcloud_token" {
  description = "Hetzner Cloud API token"
  type        = string
  sensitive   = true
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "prod"
}

variable "name" {
  description = "Name prefix for VPC resources"
  type        = string
  default     = "k3s-cluster"
}

variable "location" {
  description = "Hetzner Cloud datacenter location"
  type        = string
  default     = "fsn1"
}

variable "network_zone" {
  description = "Hetzner Cloud network zone"
  type        = string
  default     = "eu-central"
}

variable "network_cidr" {
  description = "CIDR block for the Hetzner private network"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnets" {
  description = "Public subnet definitions"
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
  description = "Private subnet definitions"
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

variable "nat_gateway_server_type" {
  description = "Server type for NAT gateways"
  type        = string
  default     = "cx22"
}

variable "nat_gateway_count" {
  description = "Number of NAT gateways (2 for HA)"
  type        = number
  default     = 2
}

variable "nat_gateway_ips" {
  description = "Private IPs for NAT gateways"
  type        = list(string)
  default     = ["10.0.1.1", "10.0.2.1"]
}

variable "enable_bastion" {
  description = "Deploy a bastion host for SSH jump access"
  type        = bool
  default     = true
}

variable "bastion_server_type" {
  description = "Server type for the bastion host"
  type        = string
  default     = "cx22"
}

variable "ssh_public_key_path" {
  description = "Path to SSH public key (empty = auto-generate)"
  type        = string
  default     = ""
}

variable "ssh_private_key_path" {
  description = "Path to SSH private key"
  type        = string
  default     = ""
}

variable "allowed_ssh_ips" {
  description = "CIDR blocks allowed to SSH to bastion"
  type        = list(string)
  default     = ["0.0.0.0/0", "::/0"]
}

variable "labels" {
  description = "Labels to apply to all resources"
  type        = map(string)
  default     = {}
}
