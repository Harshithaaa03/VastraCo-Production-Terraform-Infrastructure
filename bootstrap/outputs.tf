# ==============================================================================
# File: bootstrap/outputs.tf
# Description: Outputs exposed by the bootstrap module.
# Concepts: Output declarations, Sensitive outputs, For Expressions.
# ==============================================================================

# Output: State S3 Bucket Name
# Why: Used to configure the backend config block in subsequent phases.
output "state_bucket_name" {
  value       = aws_s3_bucket.terraform_state.id
  description = "The name of the S3 bucket created for Terraform Remote State."
}

# Output: State S3 Bucket ARN
output "state_bucket_arn" {
  value       = aws_s3_bucket.terraform_state.arn
  description = "The ARN of the S3 bucket created for Terraform Remote State."
}

# Output: DynamoDB Table Name
# Why: Used to configure state locking in the backend config block.
output "lock_table_name" {
  value       = aws_dynamodb_table.terraform_locks.name
  description = "The name of the DynamoDB table created for State Locking."
}

# Output: DynamoDB Table ARN
output "lock_table_arn" {
  value       = aws_dynamodb_table.terraform_locks.arn
  description = "The ARN of the DynamoDB table created for State Locking."
}

# Output: Operator Policies Map
# Concept Demonstrated: For Expressions
# Why: Exposes dynamically created read-only policies mapped by operator names.
output "operator_policies" {
  value       = { for name, policy in aws_iam_policy.state_read_only : name => policy.arn }
  description = "Map of operator names to their generated read-only IAM policy ARNs."
}

# Output: Admin Contact (Sensitive Output)
# Concept Demonstrated: sensitive = true
# Why: Demonstrates how sensitive data is masked during console output.
output "admin_email_address" {
  value       = var.admin_email
  description = "Contact email of the primary operations administrator."
  sensitive   = true
}
