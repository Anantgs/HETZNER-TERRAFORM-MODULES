variable "bucket_name" {
  description = "Name of the S3 bucket for Terraform state"
  type        = string
}

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB table for state locking"
  type        = string
  default     = "terraform-locks"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "shared"
}

variable "enable_versioning" {
  description = "Enable S3 bucket versioning for state history"
  type        = bool
  default     = true
}

variable "enable_encryption" {
  description = "Enable server-side encryption with AWS KMS"
  type        = bool
  default     = true
}

variable "kms_key_alias" {
  description = "Alias for the KMS key used for encryption (created if enable_encryption=true)"
  type        = string
  default     = "terraform-state"
}

variable "force_destroy" {
  description = "Allow destruction of non-empty S3 bucket (DANGEROUS — only for dev/test)"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}
