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
}
