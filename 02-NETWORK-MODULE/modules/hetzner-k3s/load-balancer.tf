# ──────────────────────────────────────────────
# Load Balancer for K3s API Server (HA access)
# ──────────────────────────────────────────────
resource "hcloud_load_balancer" "k3s_api" {
  name               = "${var.cluster_name}-api-lb"
  load_balancer_type = "lb11"
  location           = var.location

  labels = merge(local.common_labels, {
    role = "k3s-api-lb"
  })
}

# ──────────────────────────────────────────────
# Attach LB to the private network
# ──────────────────────────────────────────────
resource "hcloud_load_balancer_network" "k3s_api" {
  load_balancer_id = hcloud_load_balancer.k3s_api.id
  network_id       = var.network_id
  ip               = cidrhost(var.private_subnet_cidrs[0], 254)
}

# ──────────────────────────────────────────────
# LB Service — K3s API (6443)
# ──────────────────────────────────────────────
resource "hcloud_load_balancer_service" "k3s_api" {
  load_balancer_id = hcloud_load_balancer.k3s_api.id
  protocol         = "tcp"
  listen_port      = 6443
  destination_port = 6443

  health_check {
    protocol = "tcp"
    port     = 6443
    interval = 10
    timeout  = 5
    retries  = 3
  }
}

# ──────────────────────────────────────────────
# LB Service — HTTP (80)
# ──────────────────────────────────────────────
resource "hcloud_load_balancer_service" "http" {
  load_balancer_id = hcloud_load_balancer.k3s_api.id
  protocol         = "tcp"
  listen_port      = 80
  destination_port = 80

  health_check {
    protocol = "tcp"
    port     = 80
    interval = 10
    timeout  = 5
    retries  = 3
  }
}

# ──────────────────────────────────────────────
# LB Service — HTTPS (443)
# ──────────────────────────────────────────────
resource "hcloud_load_balancer_service" "https" {
  load_balancer_id = hcloud_load_balancer.k3s_api.id
  protocol         = "tcp"
  listen_port      = 443
  destination_port = 443

  health_check {
    protocol = "tcp"
    port     = 443
    interval = 10
    timeout  = 5
    retries  = 3
  }
}

# ──────────────────────────────────────────────
# LB Targets — K3s server nodes
# ──────────────────────────────────────────────
resource "hcloud_load_balancer_target" "k3s_server" {
  count            = var.k3s_server_count
  type             = "server"
  load_balancer_id = hcloud_load_balancer.k3s_api.id
  server_id        = hcloud_server.k3s_server[count.index].id
  use_private_ip   = true

  depends_on = [
    hcloud_load_balancer_network.k3s_api,
    hcloud_server_network.k3s_server,
  ]
}
