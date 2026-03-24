output "bucket_name" {
  description = "Name of the S3 state bucket"
  value       = aws_s3_bucket.state.id
}

output "bucket_arn" {
  description = "ARN of the S3 state bucket"
  value       = aws_s3_bucket.state.arn
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB lock table"
  value       = aws_dynamodb_table.locks.name
}

output "dynamodb_table_arn" {
  description = "ARN of the DynamoDB lock table"
  value       = aws_dynamodb_table.locks.arn
}

output "kms_key_arn" {
  description = "ARN of the KMS encryption key (null if encryption disabled)"
  value       = var.enable_encryption ? aws_kms_key.state[0].arn : null
}

output "backend_config" {
  description = "Backend configuration block to paste into your Terraform files"
  value = <<-EOT
    backend "s3" {
      bucket         = "${aws_s3_bucket.state.id}"
      key            = "<PROJECT>/terraform.tfstate"
      region         = "${aws_s3_bucket.state.region}"
      dynamodb_table = "${aws_dynamodb_table.locks.name}"
      encrypt        = true
    }
  EOT
}
