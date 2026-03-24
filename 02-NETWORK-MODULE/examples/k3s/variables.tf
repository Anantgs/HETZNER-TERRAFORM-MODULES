# ══════════════════════════════════════════════
# VPC Remote State — S3 bucket coordinates
# ══════════════════════════════════════════════
variable "vpc_state_bucket" {
  description = "S3 bucket where the VPC terraform state is stored"
  type        = string
}

variable "vpc_state_key" {
  description = "S3 key (path) for the VPC terraform state file"
  type        = string
  default     = "hetzner-vpc/terraform.tfstate"
}

variable "vpc_state_region" {
  description = "AWS region of the S3 state bucket"
  type        = string
  default     = "eu-central-1"
}

# ══════════════════════════════════════════════
# General
# ══════════════════════════════════════════════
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
  description = "Name prefix for K3s cluster resources"
  type        = string
  default     = "k3s-cluster"
}

# ══════════════════════════════════════════════
# K3s Control Plane
# ══════════════════════════════════════════════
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

# ══════════════════════════════════════════════
# App Worker Pool
# ══════════════════════════════════════════════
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

# ══════════════════════════════════════════════
# Ops Worker Pool
# ══════════════════════════════════════════════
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

# ══════════════════════════════════════════════
# Autoscaler
# ══════════════════════════════════════════════
variable "enable_autoscaler" {
  description = "Deploy cluster autoscaler"
  type        = bool
  default     = true
}

# ══════════════════════════════════════════════
# Firewall
# ══════════════════════════════════════════════
variable "allowed_k8s_api_ips" {
  description = "CIDR blocks allowed to reach K8s API (6443)"
  type        = list(string)
  default     = ["0.0.0.0/0", "::/0"]
}

# ══════════════════════════════════════════════
# Labels
# ══════════════════════════════════════════════
variable "labels" {
  description = "Labels to apply to all resources"
  type        = map(string)
  default     = {}
}
