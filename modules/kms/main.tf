# ==============================================================================
# File: modules/kms/main.tf
# Description: Customer Managed KMS Keys for encryption at rest.
# Concepts: for_each with map, Data Sources, Dynamic Policy, lifecycle.
# ==============================================================================

# ==============================================================================
# DATA SOURCES
# ==============================================================================

# Concept Demonstrated: Data Source
# Why: Fetch current AWS account ID for KMS key policy construction.
data "aws_caller_identity" "current" {}

# ==============================================================================
# LOCAL VARIABLES
# ==============================================================================

locals {
  name_prefix = "${lower(var.project)}-${var.environment}"
}

# ==============================================================================
# KMS KEYS
# ==============================================================================

# Resource: KMS Key
# Why: Customer Managed Keys (CMKs) provide full control over key rotation,
#      access policies, and auditing. AWS managed keys don't allow custom policies.
# Concept Demonstrated: for_each with map variable
# Production Use Case: Separate keys for Secrets Manager, S3, and CloudTrail
#   so that key policies can be scoped independently per service.
resource "aws_kms_key" "this" {
  for_each = var.kms_keys

  description             = each.value.description
  deletion_window_in_days = each.value.deletion_window_in_days
  enable_key_rotation     = each.value.enable_key_rotation

  # Concept Demonstrated: jsonencode() built-in function
  # Why: Constructs the key policy inline. The root account and CloudTrail
  #      service must be allowed to use the key.
  policy = jsonencode({
    Version = "2012-10-17"
    Id      = "${local.name_prefix}-${each.key}-key-policy"
    Statement = [
      {
        Sid    = "EnableRootAccountAccess"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "AllowCloudTrailEncryption"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action = [
          "kms:GenerateDataKey*",
          "kms:DescribeKey"
        ]
        Resource = "*"
      },
      {
        Sid    = "AllowCloudWatchLogs"
        Effect = "Allow"
        Principal = {
          Service = "logs.amazonaws.com"
        }
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:GenerateDataKey*",
          "kms:DescribeKey"
        ]
        Resource = "*"
      }
    ]
  })

  tags = merge(
    var.common_tags,
    {
      Name    = "${local.name_prefix}-kms-${each.key}"
      Purpose = each.key
    }
  )
}

# Resource: KMS Alias
# Why: Aliases provide human-readable names for KMS keys.
# Concept Demonstrated: for_each (iterating same map as the key resource)
resource "aws_kms_alias" "this" {
  for_each = var.kms_keys

  name          = "alias/${local.name_prefix}-${each.key}"
  target_key_id = aws_kms_key.this[each.key].key_id
}
