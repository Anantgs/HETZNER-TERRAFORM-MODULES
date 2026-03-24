# ──────────────────────────────────────────────
# Placement Group — spread NAT gateways across hosts
# ──────────────────────────────────────────────
resource "hcloud_placement_group" "nat" {
  name = "${var.name}-nat-pg"
  type = "spread"

  labels = local.common_labels
}

# ──────────────────────────────────────────────
# NAT Gateway Servers (2x for HA)
# ──────────────────────────────────────────────
resource "hcloud_server" "nat_gateway" {
  count              = var.nat_gateway_count
  name               = "${var.name}-nat-gw-${count.index + 1}"
  server_type        = var.nat_gateway_server_type
  image              = var.nat_gateway_image
  location           = var.location
  placement_group_id = hcloud_placement_group.nat.id
  ssh_keys           = [hcloud_ssh_key.default.id]
  firewall_ids       = [hcloud_firewall.nat_gateway.id]

  labels = merge(local.common_labels, {
    role = "nat-gateway"
  })

  user_data = templatefile("${path.module}/templates/nat-gateway.yaml.tpl", {
    network_cidr        = var.network_cidr
    keepalived_state    = count.index == 0 ? "MASTER" : "BACKUP"
    keepalived_priority = count.index == 0 ? 101 : 100
    keepalived_password = local.keepalived_pass
    hcloud_token        = var.hcloud_token
    network_id          = hcloud_network.main.id
    private_ip          = var.nat_gateway_ips[count.index]
    peer_ip             = var.nat_gateway_ips[(count.index + 1) % var.nat_gateway_count]
  })

  public_net {
    ipv4_enabled = true
    ipv6_enabled = true
  }

  depends_on = [
    hcloud_network_subnet.public,
  ]

  lifecycle {
    ignore_changes = [user_data]
  }
}

# ──────────────────────────────────────────────
# Attach NAT Gateways to Private Network
# ──────────────────────────────────────────────
resource "hcloud_server_network" "nat_gateway" {
  count      = var.nat_gateway_count
  server_id  = hcloud_server.nat_gateway[count.index].id
  network_id = hcloud_network.main.id
  ip         = var.nat_gateway_ips[count.index]

  depends_on = [
    hcloud_network_subnet.public,
  ]
}
