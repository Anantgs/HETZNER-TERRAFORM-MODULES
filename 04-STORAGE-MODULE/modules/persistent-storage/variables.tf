variable "hcloud_token" {
  description = "Hetzner Cloud API token (for CSI driver). Required if enable_hetzner_csi = true."
  type        = string
  sensitive   = true
  default     = ""
}

# ── Hetzner CSI ──
variable "enable_hetzner_csi" {
  description = "Install Hetzner Cloud CSI driver for block volumes"
  type        = bool
  default     = true
}

variable "hetzner_csi_version" {
  description = "Hetzner CSI driver Helm chart version"
  type        = string
  default     = "2.6.0"
}

# ── Longhorn ──
variable "enable_longhorn" {
  description = "Install Longhorn for distributed replicated storage"
  type        = bool
  default     = true
}

variable "longhorn_version" {
  description = "Longhorn Helm chart version"
  type        = string
  default     = "1.6.1"
}

variable "longhorn_namespace" {
  description = "Namespace for Longhorn"
  type        = string
  default     = "longhorn-system"
}

variable "longhorn_replica_count" {
  description = "Default number of Longhorn volume replicas"
  type        = number
  default     = 3
}

variable "longhorn_data_path" {
  description = "Host path for Longhorn data"
  type        = string
  default     = "/var/lib/longhorn"
}

variable "default_storage_class" {
  description = "Which storage class to set as default (hcloud-volumes or longhorn)"
  type        = string
  default     = "longhorn"

  validation {
    condition     = contains(["hcloud-volumes", "longhorn"], var.default_storage_class)
    error_message = "Must be 'hcloud-volumes' or 'longhorn'."
  }
}

variable "node_selector" {
  description = "Node selector for storage components"
  type        = map(string)
  default     = {}
}

variable "labels" {
  description = "Labels to apply to all resources"
  type        = map(string)
  default     = {}
}
