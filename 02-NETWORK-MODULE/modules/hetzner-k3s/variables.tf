# ══════════════════════════════════════════════
# INPUTS FROM VPC MODULE
# These variables accept outputs from hetzner-vpc
# ══════════════════════════════════════════════

variable "network_id" {
  description = "ID of the Hetzner Cloud network (from VPC module)"
  type        = string
}

variable "network_name" {
  description = "Name of the Hetzner Cloud network (from VPC module)"
  type        = string
}

variable "ssh_key_id" {
  description = "ID of the Hetzner SSH key (from VPC module)"
  type        = string
}

variable "ssh_key_name" {
  description = "Name of the Hetzner SSH key (from VPC module)"
  type        = string
}

variable "firewall_private_id" {
  description = "ID of the private-workloads firewall (from VPC module)"
  type        = string
}

variable "firewall_private_name" {
  description = "Name of the private-workloads firewall (from VPC module)"
  type        = string
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks of the private subnets (from VPC module)"
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks of the public subnets (from VPC module)"
  type        = list(string)
}

variable "bastion_public_ip" {
  description = "Public IP of the bastion host for SSH jump commands (from VPC module, null if no bastion)"
  type        = string
  default     = null
}

variable "ssh_private_key_path" {
  description = "Path to SSH private key for connection commands (from VPC module)"
  type        = string
  default     = ""
}

# ══════════════════════════════════════════════
# GENERAL
# ══════════════════════════════════════════════

variable "hcloud_token" {
  description = "Hetzner Cloud API token (used by autoscaler)"
  type        = string
  sensitive   = true
}

variable "environment" {
  description = "Environment name (e.g. dev, staging, prod)"
  type        = string
  default     = "prod"
}

variable "cluster_name" {
  description = "Name prefix for all K3s cluster resources"
  type        = string
  default     = "k3s-cluster"
}

variable "location" {
  description = "Hetzner Cloud datacenter location"
  type        = string
  default     = "fsn1"
}

variable "labels" {
  description = "Labels to apply to all resources"
  type        = map(string)
  default     = {}
}

# ══════════════════════════════════════════════
# K3s CONTROL PLANE
# ══════════════════════════════════════════════

variable "k3s_version" {
  description = "K3s version to install"
  type        = string
  default     = "v1.29.3+k3s1"
}

variable "k3s_server_count" {
  description = "Number of control plane nodes (must be odd for etcd quorum: 1, 3, 5)"
  type        = number
  default     = 3

  validation {
    condition     = var.k3s_server_count % 2 == 1
    error_message = "k3s_server_count must be an odd number (1, 3, 5) for etcd quorum."
  }
}

variable "k3s_server_type" {
  description = "Hetzner server type for control plane nodes"
  type        = string
  default     = "cx32"
}

variable "k3s_server_image" {
  description = "OS image for all K3s nodes (servers + agents)"
  type        = string
  default     = "ubuntu-24.04"
}

# ══════════════════════════════════════════════
# APP WORKER POOL
# ══════════════════════════════════════════════

variable "app_worker_count" {
  description = "Initial number of app worker nodes"
  type        = number
  default     = 2

  validation {
    condition     = var.app_worker_count <= 10
    error_message = "Hetzner spread placement groups support max 10 servers."
  }
}

variable "app_worker_min" {
  description = "Minimum number of app workers (autoscaler lower bound)"
  type        = number
  default     = 1
}

variable "app_worker_max" {
  description = "Maximum number of app workers (autoscaler upper bound)"
  type        = number
  default     = 10
}

variable "app_worker_server_type" {
  description = "Hetzner server type for app worker nodes"
  type        = string
  default     = "cx32"
}

# ══════════════════════════════════════════════
# OPS WORKER POOL
# ══════════════════════════════════════════════

variable "ops_worker_count" {
  description = "Initial number of ops worker nodes (0 = disabled)"
  type        = number
  default     = 2

  validation {
    condition     = var.ops_worker_count <= 10
    error_message = "Hetzner spread placement groups support max 10 servers."
  }
}

variable "ops_worker_min" {
  description = "Minimum number of ops workers (autoscaler lower bound)"
  type        = number
  default     = 0
}

variable "ops_worker_max" {
  description = "Maximum number of ops workers (autoscaler upper bound)"
  type        = number
  default     = 6
}

variable "ops_worker_server_type" {
  description = "Hetzner server type for ops worker nodes"
  type        = string
  default     = "cx22"
}

# ══════════════════════════════════════════════
# AUTOSCALER
# ══════════════════════════════════════════════

variable "enable_autoscaler" {
  description = "Generate cluster autoscaler Kubernetes manifest"
  type        = bool
  default     = true
}

# ══════════════════════════════════════════════
# FIREWALL (K8s API)
# ══════════════════════════════════════════════

variable "allowed_k8s_api_ips" {
  description = "CIDR blocks allowed to reach K8s API via load balancer (port 6443)"
  type        = list(string)
  default     = ["0.0.0.0/0", "::/0"]
}
