# ──────────────────────────────────────────────
# cert-manager — TLS certificate management
# ──────────────────────────────────────────────

resource "helm_release" "cert_manager" {
  name             = "cert-manager"
  repository       = "https://charts.jetstack.io"
  chart            = "cert-manager"
  version          = var.chart_version
  namespace        = var.namespace
  create_namespace = true
  wait             = true
  wait_for_jobs    = true
  timeout          = 600

  set {
    name  = "crds.enabled"
    value = tostring(var.install_crds)
  }

  set {
    name  = "crds.keep"
    value = "true"
  }

  set {
    name  = "replicaCount"
    value = tostring(var.replica_count)
  }

  set {
    name  = "prometheus.enabled"
    value = "true"
  }

  dynamic "set" {
    for_each = var.node_selector
    content {
      name  = "nodeSelector.${set.key}"
      value = set.value
    }
  }

  dynamic "set" {
    for_each = var.tolerations
    content {
      name  = "tolerations[${set.key}].key"
      value = lookup(set.value, "key", "")
    }
  }

  dynamic "set" {
    for_each = var.tolerations
    content {
      name  = "tolerations[${set.key}].operator"
      value = lookup(set.value, "operator", "Equal")
    }
  }

  dynamic "set" {
    for_each = var.tolerations
    content {
      name  = "tolerations[${set.key}].value"
      value = lookup(set.value, "value", "")
    }
  }

  dynamic "set" {
    for_each = var.tolerations
    content {
      name  = "tolerations[${set.key}].effect"
      value = lookup(set.value, "effect", "NoSchedule")
    }
  }
}

# ──────────────────────────────────────────────
# ClusterIssuers — deployed as a separate Helm release
# using raw manifests to avoid kubernetes_manifest CRD
# validation issues at plan time on first deploy.
# ──────────────────────────────────────────────
resource "helm_release" "cluster_issuers" {
  count = var.create_cluster_issuer ? 1 : 0

  name      = "cert-manager-issuers"
  namespace = var.namespace
  chart     = "${path.module}/charts/cluster-issuers"
  wait      = true
  timeout   = 120

  set {
    name  = "email"
    value = var.letsencrypt_email
  }

  depends_on = [helm_release.cert_manager]
}
