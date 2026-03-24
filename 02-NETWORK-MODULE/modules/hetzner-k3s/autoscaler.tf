# ──────────────────────────────────────────────
# Hetzner Cloud Cluster Autoscaler
# Scales app-worker and ops-worker pools based on
# pending pod resource requests.
# ──────────────────────────────────────────────

# Per-pool cloud-init: app workers get app labels, ops workers get ops labels + taints
locals {
  app_cloud_init = base64encode(templatefile("${path.module}/templates/k3s-agent.yaml.tpl", {
    k3s_version     = var.k3s_version
    k3s_token       = local.k3s_token
    agent_index     = "auto"
    private_ip      = "" # Assigned dynamically
    first_server_ip = local.server_ips[0]
    node_labels     = "node-role.kubernetes.io/app=,pool=app"
    node_taints     = ""
    pool_name       = "app-autoscaled"
  }))

  ops_cloud_init = base64encode(templatefile("${path.module}/templates/k3s-agent.yaml.tpl", {
    k3s_version     = var.k3s_version
    k3s_token       = local.k3s_token
    agent_index     = "auto"
    private_ip      = "" # Assigned dynamically
    first_server_ip = local.server_ips[0]
    node_labels     = "node-role.kubernetes.io/ops=,pool=ops"
    node_taints     = "ops-only=true:NoSchedule"
    pool_name       = "ops-autoscaled"
  }))

  # HCLOUD_CLUSTER_CONFIG: per-pool cloud-init, labels, taints
  cluster_config = base64encode(jsonencode({
    imagesForArch = {
      amd64 = var.k3s_server_image
    }
    nodeConfigs = {
      "app-worker" = {
        cloudInit = local.app_cloud_init
        labels = {
          "pool"                              = "app"
          "node-role.kubernetes.io/app"       = ""
        }
      }
      "ops-worker" = {
        cloudInit = local.ops_cloud_init
        labels = {
          "pool"                              = "ops"
          "node-role.kubernetes.io/ops"       = ""
        }
        taints = [
          {
            key    = "ops-only"
            value  = "true"
            effect = "NoSchedule"
          }
        ]
      }
    }
  }))
}

# ──────────────────────────────────────────────
# Kubernetes manifests for Cluster Autoscaler
# ──────────────────────────────────────────────
resource "local_file" "autoscaler_manifest" {
  count    = var.enable_autoscaler ? 1 : 0
  filename = "${path.module}/generated_autoscaler.yaml"

  content = <<-YAML
---
apiVersion: v1
kind: Namespace
metadata:
  name: autoscaler
---
apiVersion: v1
kind: Secret
metadata:
  name: hetzner-autoscaler
  namespace: autoscaler
type: Opaque
stringData:
  token: "${var.hcloud_token}"
  cluster-config: "${local.cluster_config}"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cluster-autoscaler
  namespace: autoscaler
  labels:
    app: cluster-autoscaler
spec:
  replicas: 1
  selector:
    matchLabels:
      app: cluster-autoscaler
  template:
    metadata:
      labels:
        app: cluster-autoscaler
    spec:
      serviceAccountName: cluster-autoscaler
      tolerations:
        - key: "node-role.kubernetes.io/control-plane"
          operator: "Exists"
          effect: "NoSchedule"
      nodeSelector:
        node-role.kubernetes.io/control-plane: ""
      priorityClassName: system-cluster-critical
      containers:
        - name: cluster-autoscaler
          image: registry.k8s.io/autoscaling/cluster-autoscaler:v1.29.0
          command:
            - /cluster-autoscaler
            - --cloud-provider=hetzner
            - --stderrthreshold=info
            - --v=4
            - --skip-nodes-with-local-storage=false
            - --skip-nodes-with-system-pods=false
            - --scale-down-delay-after-add=5m
            - --scale-down-unneeded-time=5m
            - --scale-down-utilization-threshold=0.5
            - --max-graceful-termination-sec=600
            - --balance-similar-node-groups=true
            - --expander=least-waste
            - "--nodes=${var.app_worker_min}:${var.app_worker_max}:${var.app_worker_server_type}:${var.location}:app-worker"
            - "--nodes=${var.ops_worker_min}:${var.ops_worker_max}:${var.ops_worker_server_type}:${var.location}:ops-worker"
          env:
            - name: HCLOUD_TOKEN
              valueFrom:
                secretKeyRef:
                  name: hetzner-autoscaler
                  key: token
            - name: HCLOUD_CLUSTER_CONFIG
              valueFrom:
                secretKeyRef:
                  name: hetzner-autoscaler
                  key: cluster-config
            - name: HCLOUD_NETWORK
              value: "${var.network_name}"
            - name: HCLOUD_FIREWALL
              value: "${var.firewall_private_name}"
            - name: HCLOUD_SSH_KEY
              value: "${var.ssh_key_name}"
            - name: HCLOUD_PUBLIC_IPV4
              value: "false"
            - name: HCLOUD_PUBLIC_IPV6
              value: "false"
          resources:
            requests:
              cpu: 100m
              memory: 300Mi
            limits:
              cpu: 500m
              memory: 500Mi
---
apiVersion: v1
kind: ServiceAccount
metadata:
  name: cluster-autoscaler
  namespace: autoscaler
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: cluster-autoscaler
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: cluster-admin
subjects:
  - kind: ServiceAccount
    name: cluster-autoscaler
    namespace: autoscaler
  YAML
}
