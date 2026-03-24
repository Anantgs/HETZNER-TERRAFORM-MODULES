# Monitoring Module — Prometheus + Grafana

Deploys kube-prometheus-stack (Prometheus, Grafana, AlertManager, Node Exporter) on ops worker nodes.

## Usage

```hcl
module "monitoring" {
  source = "./modules/kube-prometheus"

  grafana_admin_password  = var.grafana_password
  prometheus_retention    = "30d"
  prometheus_storage_size = "50Gi"
  schedule_on_ops_workers = true

  # Optional: Slack alerts
  slack_webhook_url = var.slack_webhook
  slack_channel     = "#k8s-alerts"
}
```

Access Grafana: `kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80`
