# ──────────────────────────────────────────────
# Hetzner Cloud Cluster Autoscaler
# Scales app-worker and ops-worker pools based on
# pending pod resource requests.
# ──────────────────────────────────────────────

# Cloud-init template for autoscaler-provisioned nodes
locals {
  # Autoscaler node group config
  autoscaler_app_pool = {
    name        = "app-worker"
    server_type = var.app_worker_server_type
    image       = var.k3s_server_image
    location    = var.location
    min         = var.app_worker_min
    max         = var.app_worker_max
    labels      = "node-role.kubernetes.io/app=,pool=app"
    taints      = ""
  }

  autoscaler_ops_pool = {
    name        = "ops-worker"
    server_type = var.ops_worker_server_type
    image       = var.k3s_server_image
    location    = var.location
    min         = var.ops_worker_min
    max         = var.ops_worker_max
    labels      = "node-role.kubernetes.io/ops=,pool=ops"
    taints      = "ops-only=true:NoSchedule"
  }

  # Autoscaler cloud-init for dynamically provisioned nodes
  autoscaler_cloud_init = base64encode(templatefile("${path.module}/templates/k3s-agent.yaml.tpl", {
    k3s_version     = var.k3s_version
    k3s_token       = local.k3s_token
    agent_index     = "auto"
    private_ip      = "" # Assigned dynamically by Hetzner
    first_server_ip = cidrhost(var.private_subnet_cidrs[0], 10)
    node_labels     = "" # Set by autoscaler
    node_taints     = "" # Set by autoscaler
    pool_name       = "autoscaler"
  }))
}

# ──────────────────────────────────────────────
# Kubernetes manifests for Cluster Autoscaler
# Generated as a local file for easy kubectl apply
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
      name: hetzner-cloud-autoscaler
      namespace: autoscaler
    type: Opaque
    stringData:
      cloud-config: |
        {
          "token": "${var.hcloud_token}",
          "network": "${var.network_name}",
          "firewall": "${var.firewall_private_name}",
          "ssh_key": "${var.ssh_key_name}",
          "node_pools": [
            {
              "name": "${local.autoscaler_app_pool.name}",
              "server_type": "${local.autoscaler_app_pool.server_type}",
              "image": "${local.autoscaler_app_pool.image}",
              "location": "${local.autoscaler_app_pool.location}",
              "min_size": ${local.autoscaler_app_pool.min},
              "max_size": ${local.autoscaler_app_pool.max},
              "labels": {
                "pool": "app",
                "node-role.kubernetes.io/app": ""
              }
            },
            {
              "name": "${local.autoscaler_ops_pool.name}",
              "server_type": "${local.autoscaler_ops_pool.server_type}",
              "image": "${local.autoscaler_ops_pool.image}",
              "location": "${local.autoscaler_ops_pool.location}",
              "min_size": ${local.autoscaler_ops_pool.min},
              "max_size": ${local.autoscaler_ops_pool.max},
              "labels": {
                "pool": "ops",
                "node-role.kubernetes.io/ops": ""
              },
              "taints": [
                {
                  "key": "ops-only",
                  "value": "true",
                  "effect": "NoSchedule"
                }
              ]
            }
          ]
        }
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
            node-role.kubernetes.io/control-plane: "true"
          priorityClassName: system-cluster-critical
          containers:
            - name: cluster-autoscaler
              image: registry.k8s.io/autoscaling/cluster-autoscaler:v1.29.0
              command:
                - /cluster-autoscaler
                - --cloud-provider=hetzner
                - --cloud-config=/config/cloud-config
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
              volumeMounts:
                - name: cloud-config
                  mountPath: /config
                  readOnly: true
              resources:
                requests:
                  cpu: 100m
                  memory: 300Mi
                limits:
                  cpu: 500m
                  memory: 500Mi
          volumes:
            - name: cloud-config
              secret:
                secretName: hetzner-cloud-autoscaler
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
