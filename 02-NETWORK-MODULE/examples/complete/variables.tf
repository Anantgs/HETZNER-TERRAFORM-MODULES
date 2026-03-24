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

variable "cluster_name" {
  description = "Name prefix for all resources"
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

variable "k3s_version" {
  description = "K3s version to install"
  type        = string
  default     = "v1.29.3+k3s1"
}

variable "k3s_server_count" {
  description = "Number of control plane nodes (must be odd: 1, 3, 5)"
  type        = number
  default     = 3
}

variable "k3s_server_type" {
  description = "Server type for control plane nodes"
  type        = string
  default     = "cx32"
}

variable "k3s_server_image" {
  description = "OS image for K3s nodes"
  type        = string
  default     = "ubuntu-24.04"
}

# App Worker Pool
variable "app_worker_count" {
  description = "Initial number of app workers"
  type        = number
  default     = 2
}

variable "app_worker_min" {
  description = "Min app workers (autoscaler)"
  type        = number
  default     = 1
}

variable "app_worker_max" {
  description = "Max app workers (autoscaler)"
  type        = number
  default     = 10
}

variable "app_worker_server_type" {
  description = "Server type for app workers"
  type        = string
  default     = "cx32"
}

# Ops Worker Pool
variable "ops_worker_count" {
  description = "Initial number of ops workers (0 = disabled)"
  type        = number
  default     = 2
}

variable "ops_worker_min" {
  description = "Min ops workers (autoscaler)"
  type        = number
  default     = 0
}

variable "ops_worker_max" {
  description = "Max ops workers (autoscaler)"
  type        = number
  default     = 6
}

variable "ops_worker_server_type" {
  description = "Server type for ops workers"
  type        = string
  default     = "cx22"
}

# Autoscaler
variable "enable_autoscaler" {
  description = "Deploy cluster autoscaler"
  type        = bool
  default     = true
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

variable "allowed_k8s_api_ips" {
  description = "CIDR blocks allowed to reach K8s API (6443)"
  type        = list(string)
  default     = ["0.0.0.0/0", "::/0"]
}

variable "labels" {
  description = "Labels to apply to all resources"
  type        = map(string)
  default     = {}
}
