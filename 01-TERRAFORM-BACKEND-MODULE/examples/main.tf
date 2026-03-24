terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

variable "aws_region" {
  type    = string
  default = "eu-central-1"
}

module "backend" {
  source = "../modules/s3-backend"

  bucket_name         = "my-terraform-state"
  dynamodb_table_name = "terraform-locks"
  environment         = "shared"
  enable_encryption   = true
  kms_key_alias       = "terraform-state"

  tags = {
    team = "platform"
  }
}

output "backend_config" {
  value = module.backend.backend_config
}
