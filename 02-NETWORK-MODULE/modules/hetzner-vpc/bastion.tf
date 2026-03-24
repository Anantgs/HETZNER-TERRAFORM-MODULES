# ──────────────────────────────────────────────
# Bastion Host — SSH jump box in public subnet
# ──────────────────────────────────────────────
resource "hcloud_server" "bastion" {
  count        = var.enable_bastion ? 1 : 0
  name         = "${var.name}-bastion"
  server_type  = var.bastion_server_type
  image        = var.bastion_image
  location     = var.location
  ssh_keys     = [hcloud_ssh_key.default.id]
  firewall_ids = [hcloud_firewall.bastion.id]

  labels = merge(local.common_labels, {
    role = "bastion"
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
# Attach Bastion to Private Network
# ──────────────────────────────────────────────
resource "hcloud_server_network" "bastion" {
  count      = var.enable_bastion ? 1 : 0
  server_id  = hcloud_server.bastion[0].id
  network_id = hcloud_network.main.id
  ip         = cidrhost(var.public_subnets[0].cidr, 100)

  depends_on = [
    hcloud_network_subnet.public,
  ]
}
