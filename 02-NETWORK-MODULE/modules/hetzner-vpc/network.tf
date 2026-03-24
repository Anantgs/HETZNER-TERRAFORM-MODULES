# ──────────────────────────────────────────────
# Hetzner Cloud Private Network (VPC)
# ──────────────────────────────────────────────
resource "hcloud_network" "main" {
  name     = "${var.name}-network"
  ip_range = var.network_cidr

  labels = merge(local.common_labels, {
    component = "network"
  })
}

# ──────────────────────────────────────────────
# Public Subnets
# ──────────────────────────────────────────────
resource "hcloud_network_subnet" "public" {
  count        = length(var.public_subnets)
  network_id   = hcloud_network.main.id
  type         = "cloud"
  network_zone = var.network_zone
  ip_range     = var.public_subnets[count.index].cidr
}

# ──────────────────────────────────────────────
# Private Subnets
# ──────────────────────────────────────────────
resource "hcloud_network_subnet" "private" {
  count        = length(var.private_subnets)
  network_id   = hcloud_network.main.id
  type         = "cloud"
  network_zone = var.network_zone
  ip_range     = var.private_subnets[count.index].cidr
}

# ──────────────────────────────────────────────
# Default route via primary NAT gateway
# ──────────────────────────────────────────────
resource "hcloud_network_route" "nat_route" {
  network_id  = hcloud_network.main.id
  destination = "0.0.0.0/0"
  gateway     = var.nat_gateway_ips[0]

  depends_on = [
    hcloud_network_subnet.public,
    hcloud_network_subnet.private,
    hcloud_server_network.nat_gateway,
  ]

  # The keepalived failover script changes this route via API when
  # the primary NAT gateway goes down. Don't revert it on next apply.
  lifecycle {
    ignore_changes = [gateway]
  }
}
