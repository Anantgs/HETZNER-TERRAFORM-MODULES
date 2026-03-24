output "namespace" {
  description = "Namespace where the monitoring stack is installed"
  value       = helm_release.kube_prometheus.namespace
}

output "grafana_url" {
  description = "Grafana URL (if ingress enabled)"
  value       = var.grafana_ingress_enabled ? "https://${var.grafana_ingress_host}" : "kubectl port-forward -n ${var.namespace} svc/kube-prometheus-stack-grafana 3000:80"
}

output "prometheus_url" {
  description = "Prometheus port-forward command"
  value       = "kubectl port-forward -n ${var.namespace} svc/kube-prometheus-stack-prometheus 9090:9090"
}

output "alertmanager_url" {
  description = "AlertManager port-forward command"
  value       = var.alertmanager_enabled ? "kubectl port-forward -n ${var.namespace} svc/kube-prometheus-stack-alertmanager 9093:9093" : null
}
