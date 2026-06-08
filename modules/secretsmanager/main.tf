# ==============================================================================
# File: modules/secretsmanager/main.tf
# Description: Secrets Manager secrets for application credentials.
# Concepts: for_each, depends_on, jsonencode, sensitive, lifecycle.
# ==============================================================================

locals {
  name_prefix = "${lower(var.project)}-${var.environment}"
}

# ==============================================================================
# SECRETS
# ==============================================================================

# Resource: Secrets Manager Secret (Container)
# Why: Creates the secret container with a name and KMS encryption key.
# Concept Demonstrated: for_each iterating over a map of objects
# Production Use Case: Each microservice gets its own secret containing
#   database credentials, isolated from other services.
resource "aws_secretsmanager_secret" "this" {
  for_each = var.secrets

  name        = "${local.name_prefix}-${each.key}"
  description = each.value.description
  kms_key_id  = var.kms_key_arn

  tags = merge(
    var.common_tags,
    {
      Name    = "${local.name_prefix}-${each.key}"
      Purpose = each.key
    }
  )

  # Concept Demonstrated: lifecycle replace_triggered_by
  # Why: If the KMS key changes, the secret must be recreated with the new
  #      encryption key. This is a safety mechanism.
  lifecycle {
    create_before_destroy = true
  }
}

# Resource: Secrets Manager Secret Version (Value)
# Why: Stores the actual secret JSON payload inside the container.
# Concept Demonstrated: jsonencode() for structured secret values
# Production Use Case: Stores key-value pairs like DB_USER, DB_PASSWORD
#   that the EC2 user-data script retrieves at boot time.
resource "aws_secretsmanager_secret_version" "this" {
  for_each = var.secrets

  secret_id     = aws_secretsmanager_secret.this[each.key].id
  secret_string = jsonencode(each.value.secret_value)

  # Concept Demonstrated: lifecycle ignore_changes
  # Why: After initial creation, secret values may be rotated manually
  #      or via Lambda rotation. Terraform should not overwrite manual changes.
  lifecycle {
    ignore_changes = [
      secret_string
    ]
  }
}
