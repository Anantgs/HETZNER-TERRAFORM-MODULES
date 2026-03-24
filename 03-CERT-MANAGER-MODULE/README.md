# cert-manager Module — TLS with Let's Encrypt

Installs cert-manager via Helm and creates Let's Encrypt ClusterIssuers (prod + staging).

## Usage

```hcl
module "cert_manager" {
  source = "./modules/cert-manager"

  letsencrypt_email = "admin@example.com"
  replica_count     = 2
}
```

Annotate Ingress objects to auto-provision TLS certificates:

```yaml
annotations:
  cert-manager.io/cluster-issuer: "letsencrypt-prod"
```
