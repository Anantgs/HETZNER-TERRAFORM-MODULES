# ──────────────────────────────────────────────
# Monitoring — kube-prometheus-stack
# Prometheus + Grafana + AlertManager + Node Exporter
# ──────────────────────────────────────────────

locals {
  ops_node_selector = var.schedule_on_ops_workers ? {
    "pool" = "ops"
  } : {}

  ops_tolerations = var.schedule_on_ops_workers ? [
    {
      key      = "ops-only"
      operator = "Equal"
      value    = "true"
      effect   = "NoSchedule"
    }
  ] : []
}

resource "helm_release" "kube_prometheus" {
  name             = "kube-prometheus-stack"
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "kube-prometheus-stack"
  version          = var.chart_version
  namespace        = var.namespace
  create_namespace = true
  wait             = true
  timeout          = 900

  # ── Grafana ──
  set {
    name  = "grafana.adminPassword"
    value = var.grafana_admin_password
  }

  set {
    name  = "grafana.persistence.enabled"
    value = "true"
  }

  set {
    name  = "grafana.persistence.size"
    value = var.grafana_storage_size
  }

  set {
    name  = "grafana.ingress.enabled"
    value = tostring(var.grafana_ingress_enabled)
  }

  set {
    name  = "grafana.ingress.hosts[0]"
    value = var.grafana_ingress_host
  }

  dynamic "set" {
    for_each = local.ops_node_selector
    content {
      name  = "grafana.nodeSelector.${set.key}"
      value = set.value
    }
  }

  dynamic "set" {
    for_each = local.ops_tolerations
    content {
      name  = "grafana.tolerations[${set.key}].key"
      value = set.value.key
    }
  }

  dynamic "set" {
    for_each = local.ops_tolerations
    content {
      name  = "grafana.tolerations[${set.key}].operator"
      value = set.value.operator
    }
  }

  dynamic "set" {
    for_each = local.ops_tolerations
    content {
      name  = "grafana.tolerations[${set.key}].value"
      value = set.value.value
    }
  }

  dynamic "set" {
    for_each = local.ops_tolerations
    content {
      name  = "grafana.tolerations[${set.key}].effect"
      value = set.value.effect
    }
  }

  # ── Prometheus ──
  set {
    name  = "prometheus.prometheusSpec.retention"
    value = var.prometheus_retention
  }

  set {
    name  = "prometheus.prometheusSpec.replicas"
    value = tostring(var.prometheus_replicas)
  }

  set {
    name  = "prometheus.prometheusSpec.storageSpec.volumeClaimTemplate.spec.resources.requests.storage"
    value = var.prometheus_storage_size
  }

  dynamic "set" {
    for_each = local.ops_node_selector
    content {
      name  = "prometheus.prometheusSpec.nodeSelector.${set.key}"
      value = set.value
    }
  }

  dynamic "set" {
    for_each = local.ops_tolerations
    content {
      name  = "prometheus.prometheusSpec.tolerations[${set.key}].key"
      value = set.value.key
    }
  }

  dynamic "set" {
    for_each = local.ops_tolerations
    content {
      name  = "prometheus.prometheusSpec.tolerations[${set.key}].operator"
      value = set.value.operator
    }
  }

  dynamic "set" {
    for_each = local.ops_tolerations
    content {
      name  = "prometheus.prometheusSpec.tolerations[${set.key}].value"
      value = set.value.value
    }
  }

  dynamic "set" {
    for_each = local.ops_tolerations
    content {
      name  = "prometheus.prometheusSpec.tolerations[${set.key}].effect"
      value = set.value.effect
    }
  }

  # ── AlertManager ──
  set {
    name  = "alertmanager.enabled"
    value = tostring(var.alertmanager_enabled)
  }

  # ── Node Exporter — runs on ALL nodes ──
  set {
    name  = "nodeExporter.enabled"
    value = "true"
  }

  set {
    name  = "prometheus-node-exporter.tolerations[0].operator"
    value = "Exists"
  }
}

# ──────────────────────────────────────────────
# AlertManager Slack Config (optional)
# ──────────────────────────────────────────────
resource "helm_release" "alertmanager_config" {
  count = var.slack_webhook_url != "" ? 1 : 0

  name      = "alertmanager-config"
  chart     = "${path.module}/charts/alertmanager-config"
  namespace = var.namespace
  wait      = true

  set {
    name  = "slack.webhookUrl"
    value = var.slack_webhook_url
  }

  set {
    name  = "slack.channel"
    value = var.slack_channel
  }

  depends_on = [helm_release.kube_prometheus]
}
