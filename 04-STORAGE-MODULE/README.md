# Storage Module — Hetzner CSI + Longhorn

Persistent storage for K3s: Hetzner Cloud block volumes (CSI) and Longhorn replicated storage.

## Usage

```hcl
module "storage" {
  source = "./modules/persistent-storage"

  hcloud_token          = var.hcloud_token
  enable_hetzner_csi    = true
  enable_longhorn       = true
  default_storage_class = "longhorn"
  longhorn_replica_count = 3
}
```

Creates two StorageClasses: `hcloud-volumes` (network block) and `longhorn` (distributed replicated).
