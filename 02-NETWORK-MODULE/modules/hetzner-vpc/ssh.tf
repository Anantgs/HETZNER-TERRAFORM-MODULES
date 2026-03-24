# ──────────────────────────────────────────────
# Generate SSH key pair (if no public key path given)
# ──────────────────────────────────────────────
resource "tls_private_key" "ssh" {
  count     = var.ssh_public_key_path == "" ? 1 : 0
  algorithm = "ED25519"
}

resource "local_file" "ssh_private_key" {
  count           = var.ssh_public_key_path == "" ? 1 : 0
  content         = tls_private_key.ssh[0].private_key_openssh
  filename        = "${path.module}/generated_ssh_key"
  file_permission = "0600"
}

resource "local_file" "ssh_public_key" {
  count           = var.ssh_public_key_path == "" ? 1 : 0
  content         = tls_private_key.ssh[0].public_key_openssh
  filename        = "${path.module}/generated_ssh_key.pub"
  file_permission = "0644"
}

# ──────────────────────────────────────────────
# Hetzner SSH Key resource
# ──────────────────────────────────────────────
resource "hcloud_ssh_key" "default" {
  name       = "${var.name}-ssh-key"
  public_key = var.ssh_public_key_path != "" ? file(var.ssh_public_key_path) : tls_private_key.ssh[0].public_key_openssh

  labels = local.common_labels
}
