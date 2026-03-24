locals {
  common_labels = merge(var.labels, {
    environment = var.environment
    managed_by  = "terraform"
    vpc         = var.name
  })
}

# ──────────────────────────────────────────────
# Random keepalived password if none provided
# ──────────────────────────────────────────────
resource "random_password" "keepalived" {
  count   = var.keepalived_password == "" ? 1 : 0
  length  = 16
  special = false
}

locals {
  keepalived_pass = var.keepalived_password != "" ? var.keepalived_password : random_password.keepalived[0].result
}
