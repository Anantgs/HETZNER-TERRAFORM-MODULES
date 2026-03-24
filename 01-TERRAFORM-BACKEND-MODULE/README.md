# Terraform Backend Module — S3 + DynamoDB

Creates an S3 bucket (versioned, encrypted, private) and DynamoDB table for Terraform state locking.

## Usage

```hcl
module "backend" {
  source = "./modules/s3-backend"

  bucket_name         = "my-terraform-state"
  dynamodb_table_name = "terraform-locks"
  enable_encryption   = true
}
```

Then paste the output `backend_config` into your Terraform files.

## Deploy

```bash
cd examples && terraform init && terraform apply
```
