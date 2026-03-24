# ──────────────────────────────────────────────
# Placement Groups — spread workers across hosts
# ──────────────────────────────────────────────
resource "hcloud_placement_group" "app_worker" {
  name = "${var.cluster_name}-app-worker-pg"
  type = "spread"

  labels = local.common_labels
}

resource "hcloud_placement_group" "ops_worker" {
  count = var.ops_worker_count > 0 ? 1 : 0
  name  = "${var.cluster_name}-ops-worker-pg"
  type  = "spread"

  labels = local.common_labels
}

# ══════════════════════════════════════════════
# APP WORKER POOL (application workloads)
# Label: node-role=app
# ══════════════════════════════════════════════
resource "hcloud_server" "app_worker" {
  count              = var.app_worker_count
  name               = "${var.cluster_name}-app-worker-${count.index + 1}"
  server_type        = var.app_worker_server_type
  image              = var.k3s_server_image
  location           = var.location
  placement_group_id = hcloud_placement_group.app_worker.id
  ssh_keys           = [var.ssh_key_id]
  firewall_ids       = [var.firewall_private_id]

  labels = merge(local.common_labels, {
    role        = "k3s-agent"
    worker_pool = "app"
    autoscaler  = var.enable_autoscaler ? "true" : "false"
  })

  user_data = templatefile("${path.module}/templates/k3s-agent.yaml.tpl", {
    k3s_version     = var.k3s_version
    k3s_token       = local.k3s_token
    agent_index     = tostring(count.index)
    private_ip      = cidrhost(var.private_subnet_cidrs[count.index % length(var.private_subnet_cidrs)], count.index + 20)
    first_server_ip = cidrhost(var.private_subnet_cidrs[0], 10)
    node_labels     = "node-role.kubernetes.io/app=,pool=app"
    node_taints     = ""
    pool_name       = "app"
  })

  # No public IP — workers are in private subnets behind NAT
  public_net {
    ipv4_enabled = false
    ipv6_enabled = false
  }

  # VPC resources are managed by the VPC module

  depends_on = [
    hcloud_server.k3s_server,
  ]

  lifecycle {
    ignore_changes = [user_data]
  }
}

resource "hcloud_server_network" "app_worker" {
  count      = var.app_worker_count
  server_id  = hcloud_server.app_worker[count.index].id
  network_id = var.network_id
  ip         = cidrhost(var.private_subnet_cidrs[count.index % length(var.private_subnet_cidrs)], count.index + 20)
}

# ══════════════════════════════════════════════
# OPS WORKER POOL (monitoring, logging, CI/CD)
# Label: node-role=ops
# Taint: ops-only=true:NoSchedule (only ops pods land here)
# ══════════════════════════════════════════════
resource "hcloud_server" "ops_worker" {
  count              = var.ops_worker_count
  name               = "${var.cluster_name}-ops-worker-${count.index + 1}"
  server_type        = var.ops_worker_server_type
  image              = var.k3s_server_image
  location           = var.location
  placement_group_id = var.ops_worker_count > 0 ? hcloud_placement_group.ops_worker[0].id : null
  ssh_keys           = [var.ssh_key_id]
  firewall_ids       = [var.firewall_private_id]

  labels = merge(local.common_labels, {
    role        = "k3s-agent"
    worker_pool = "ops"
    autoscaler  = var.enable_autoscaler ? "true" : "false"
  })

  user_data = templatefile("${path.module}/templates/k3s-agent.yaml.tpl", {
    k3s_version     = var.k3s_version
    k3s_token       = local.k3s_token
    agent_index     = tostring(count.index)
    private_ip      = cidrhost(var.private_subnet_cidrs[count.index % length(var.private_subnet_cidrs)], count.index + 50)
    first_server_ip = cidrhost(var.private_subnet_cidrs[0], 10)
    node_labels     = "node-role.kubernetes.io/ops=,pool=ops"
    node_taints     = "ops-only=true:NoSchedule"
    pool_name       = "ops"
  })

  # No public IP — workers are in private subnets behind NAT
  public_net {
    ipv4_enabled = false
    ipv6_enabled = false
  }

  # VPC resources are managed by the VPC module

  depends_on = [
    hcloud_server.k3s_server,
  ]

  lifecycle {
    ignore_changes = [user_data]
  }
}

resource "hcloud_server_network" "ops_worker" {
  count      = var.ops_worker_count
  server_id  = hcloud_server.ops_worker[count.index].id
  network_id = var.network_id
  ip         = cidrhost(var.private_subnet_cidrs[count.index % length(var.private_subnet_cidrs)], count.index + 50)
}
