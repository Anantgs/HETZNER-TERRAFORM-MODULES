output "hetzner_csi_installed" {
  description = "Whether Hetzner CSI driver is installed"
  value       = var.enable_hetzner_csi
}

output "longhorn_installed" {
  description = "Whether Longhorn is installed"
  value       = var.enable_longhorn
}

output "longhorn_namespace" {
  description = "Namespace where Longhorn is installed"
  value       = var.enable_longhorn ? var.longhorn_namespace : null
}

output "default_storage_class" {
  description = "Name of the default StorageClass"
  value       = var.default_storage_class
}
