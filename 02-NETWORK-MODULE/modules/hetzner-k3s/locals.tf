# ──────────────────────────────────────────────
# Random K3s cluster token
# ──────────────────────────────────────────────
resource "random_password" "k3s_token" {
  length  = 48
  special = false
}

locals {
  k3s_token = random_password.k3s_token.result

  common_labels = merge(var.labels, {
    environment = var.environment
    managed_by  = "terraform"
    cluster     = var.cluster_name
  })

  # Compute IPs once — used in both user_data and server_network
  server_ips = [
    for i in range(var.k3s_server_count) :
    cidrhost(var.private_subnet_cidrs[i % length(var.private_subnet_cidrs)], i + 10)
  ]

  app_worker_ips = [
    for i in range(var.app_worker_count) :
    cidrhost(var.private_subnet_cidrs[i % length(var.private_subnet_cidrs)], i + 20)
  ]

  ops_worker_ips = [
    for i in range(var.ops_worker_count) :
    cidrhost(var.private_subnet_cidrs[i % length(var.private_subnet_cidrs)], i + 50)
  ]
}
