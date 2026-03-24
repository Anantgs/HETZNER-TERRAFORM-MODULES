output "namespace" {
  description = "Namespace where cert-manager is installed"
  value       = helm_release.cert_manager.namespace
}

output "chart_version" {
  description = "Installed cert-manager chart version"
  value       = helm_release.cert_manager.version
}

output "cluster_issuer_prod" {
  description = "Name of the Let's Encrypt production ClusterIssuer"
  value       = var.create_cluster_issuer ? "letsencrypt-prod" : null
}

output "cluster_issuer_staging" {
  description = "Name of the Let's Encrypt staging ClusterIssuer"
  value       = var.create_cluster_issuer ? "letsencrypt-staging" : null
}
