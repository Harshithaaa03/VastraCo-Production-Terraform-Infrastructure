# ==============================================================================
# File: modules/kms/outputs.tf
# Description: Outputs from the KMS module.
# Concepts: For Expressions, map transformation.
# ==============================================================================

# Concept Demonstrated: For Expression (map transformation)
# Why: Transforms the for_each resource map into a simple key→ARN lookup map.
# Production Use Case: Other modules reference specific key ARNs by purpose name
#   e.g., module.kms.key_arns["secrets"] for Secrets Manager encryption.
output "key_arns" {
  value       = { for name, key in aws_kms_key.this : name => key.arn }
  description = "Map of KMS key names to their ARNs."
}

output "key_ids" {
  value       = { for name, key in aws_kms_key.this : name => key.key_id }
  description = "Map of KMS key names to their Key IDs."
}

output "alias_arns" {
  value       = { for name, alias in aws_kms_alias.this : name => alias.arn }
  description = "Map of KMS alias names to their ARNs."
}
