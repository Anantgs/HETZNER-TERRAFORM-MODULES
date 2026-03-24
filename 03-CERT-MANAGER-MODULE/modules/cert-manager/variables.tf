variable "namespace" {
  description = "Kubernetes namespace for cert-manager"
  type        = string
  default     = "cert-manager"
}

variable "chart_version" {
  description = "cert-manager Helm chart version"
  type        = string
  default     = "v1.14.4"
}

variable "letsencrypt_email" {
  description = "Email for Let's Encrypt registration (ACME account)"
  type        = string
}

variable "create_cluster_issuer" {
  description = "Create a ClusterIssuer for Let's Encrypt production + staging"
  type        = bool
  default     = true
}

variable "default_issuer" {
  description = "Default ClusterIssuer name (letsencrypt-prod or letsencrypt-staging)"
  type        = string
  default     = "letsencrypt-prod"
}

variable "install_crds" {
  description = "Install cert-manager CRDs via Helm"
  type        = bool
  default     = true
}

variable "replica_count" {
  description = "Number of cert-manager controller replicas"
  type        = number
  default     = 2
}

variable "node_selector" {
  description = "Node selector for cert-manager pods"
  type        = map(string)
  default     = {}
}

variable "tolerations" {
  description = "Tolerations for cert-manager pods (JSON list)"
  type        = list(map(string))
  default     = []
}

variable "labels" {
  description = "Labels to apply to all resources"
  type        = map(string)
  default     = {}
}
