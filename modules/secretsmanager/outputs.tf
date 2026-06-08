# ==============================================================================
# File: modules/secretsmanager/outputs.tf
# Description: Outputs from the Secrets Manager module.
# Concepts: For Expressions, Sensitive outputs.
# ==============================================================================

# Concept Demonstrated: For Expression with sensitive output
# Why: Secret ARNs are needed by IAM policies to scope access,
#      but the values themselves should never appear in logs.
output "secret_arns" {
  value       = { for name, secret in aws_secretsmanager_secret.this : name => secret.arn }
  description = "Map of secret names to their ARNs."
  sensitive   = true
}

output "secret_ids" {
  value       = { for name, secret in aws_secretsmanager_secret.this : name => secret.id }
  description = "Map of secret names to their IDs."
  sensitive   = true
}

# Concept Demonstrated: Splat-like list output from for_each
# Why: Provides a flat list of all secret ARNs for IAM policy Resource blocks.
output "secret_arn_list" {
  value       = [for secret in aws_secretsmanager_secret.this : secret.arn]
  description = "List of all secret ARNs."
  sensitive   = true
}
