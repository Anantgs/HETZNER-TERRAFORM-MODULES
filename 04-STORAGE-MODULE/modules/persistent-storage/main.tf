# ──────────────────────────────────────────────
# Persistent Storage — Hetzner CSI + Longhorn
# ──────────────────────────────────────────────

# ══════════════════════════════════════════════
# Hetzner Cloud CSI Driver (block volumes)
# ══════════════════════════════════════════════
resource "kubernetes_secret" "hcloud_csi" {
  count = var.enable_hetzner_csi ? 1 : 0

  metadata {
    name      = "hcloud-csi"
    namespace = "kube-system"
  }

  data = {
    token = var.hcloud_token
  }
}

resource "helm_release" "hcloud_csi" {
  count = var.enable_hetzner_csi ? 1 : 0

  name             = "hcloud-csi"
  repository       = "https://charts.hetzner.cloud"
  chart            = "hcloud-csi"
  version          = var.hetzner_csi_version
  namespace        = "kube-system"
  wait             = true
  timeout          = 600

  set {
    name  = "storageClasses[0].name"
    value = "hcloud-volumes"
  }

  set {
    name  = "storageClasses[0].defaultStorageClass"
    value = var.default_storage_class == "hcloud-volumes" ? "true" : "false"
  }

  set {
    name  = "storageClasses[0].reclaimPolicy"
    value = "Delete"
  }

  depends_on = [kubernetes_secret.hcloud_csi]
}

# ══════════════════════════════════════════════
# Longhorn (distributed replicated storage)
# ══════════════════════════════════════════════
resource "helm_release" "longhorn" {
  count = var.enable_longhorn ? 1 : 0

  name             = "longhorn"
  repository       = "https://charts.longhorn.io"
  chart            = "longhorn"
  version          = var.longhorn_version
  namespace        = var.longhorn_namespace
  create_namespace = true
  wait             = true
  timeout          = 900

  set {
    name  = "defaultSettings.defaultReplicaCount"
    value = tostring(var.longhorn_replica_count)
  }

  set {
    name  = "defaultSettings.defaultDataPath"
    value = var.longhorn_data_path
  }

  set {
    name  = "persistence.defaultClass"
    value = var.default_storage_class == "longhorn" ? "true" : "false"
  }

  set {
    name  = "persistence.defaultClassReplicaCount"
    value = tostring(var.longhorn_replica_count)
  }

  # Enable Prometheus metrics
  set {
    name  = "metrics.serviceMonitor.enabled"
    value = "true"
  }

  # Recurring snapshot schedule (daily)
  set {
    name  = "defaultSettings.backupTarget"
    value = ""
  }

  dynamic "set" {
    for_each = var.node_selector
    content {
      name  = "longhornManager.nodeSelector.${set.key}"
      value = set.value
    }
  }
}
