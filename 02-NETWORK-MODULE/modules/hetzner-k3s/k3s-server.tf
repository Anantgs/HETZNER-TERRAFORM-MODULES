# ──────────────────────────────────────────────
# Placement Group — spread K3s servers across hosts
# ──────────────────────────────────────────────
resource "hcloud_placement_group" "k3s_server" {
  name = "${var.cluster_name}-server-pg"
  type = "spread"

  labels = local.common_labels
}

# ──────────────────────────────────────────────
# K3s Server (Control Plane) Nodes — PRIVATE (EKS-style)
# No public IPs. Outbound via NAT. API exposed via LB.
# ──────────────────────────────────────────────
resource "hcloud_server" "k3s_server" {
  count              = var.k3s_server_count
  name               = "${var.cluster_name}-server-${count.index + 1}"
  server_type        = var.k3s_server_type
  image              = var.k3s_server_image
  location           = var.location
  placement_group_id = hcloud_placement_group.k3s_server.id
  ssh_keys           = [var.ssh_key_id]
  firewall_ids       = [var.firewall_private_id]

  labels = merge(local.common_labels, {
    role = "k3s-server"
  })

  user_data = templatefile("${path.module}/templates/k3s-server.yaml.tpl", {
    k3s_version     = var.k3s_version
    k3s_token       = local.k3s_token
    server_index    = tostring(count.index)
    private_ip      = cidrhost(var.private_subnet_cidrs[count.index % length(var.private_subnet_cidrs)], count.index + 10)
    first_server_ip = cidrhost(var.private_subnet_cidrs[0], 10)
    lb_address      = "" # Populated after LB creation
  })

  # No public IP — control plane is fully private (EKS-style)
  public_net {
    ipv4_enabled = false
    ipv6_enabled = false
  }

  # VPC resources (network, subnets, NAT) are managed by the VPC module
  # and must exist before this module is applied

  lifecycle {
    ignore_changes = [user_data]
  }
}

# ──────────────────────────────────────────────
# Attach K3s Servers to Private Network
# ──────────────────────────────────────────────
resource "hcloud_server_network" "k3s_server" {
  count      = var.k3s_server_count
  server_id  = hcloud_server.k3s_server[count.index].id
  network_id = var.network_id
  ip         = cidrhost(var.private_subnet_cidrs[count.index % length(var.private_subnet_cidrs)], count.index + 10)
}
