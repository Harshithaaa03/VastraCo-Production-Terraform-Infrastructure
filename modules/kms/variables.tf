# ==============================================================================
# File: modules/kms/variables.tf
# Description: Input variables for the KMS module.
# Concepts: Variables, Map of Objects, Validation.
# ==============================================================================

variable "project" {
  type        = string
  description = "Project name used in resource naming."
}

variable "environment" {
  type        = string
  description = "Environment name derived from terraform.workspace."
}

# Concept Demonstrated: Map of Objects variable
# Why: Allows dynamic creation of multiple KMS keys from a single variable.
# Production Use Case: Each key serves a different encryption purpose
#   (Secrets Manager, S3 Product Images, CloudTrail logs).
variable "kms_keys" {
  type = map(object({
    description             = string
    deletion_window_in_days = number
    enable_key_rotation     = bool
  }))
  description = "Map of KMS key configurations to create."
  default = {
    secrets = {
      description             = "KMS key for Secrets Manager encryption"
      deletion_window_in_days = 7
      enable_key_rotation     = true
    }
    s3 = {
      description             = "KMS key for S3 Product Images encryption"
      deletion_window_in_days = 7
      enable_key_rotation     = true
    }
    cloudtrail = {
      description             = "KMS key for CloudTrail log encryption"
      deletion_window_in_days = 7
      enable_key_rotation     = true
    }
  }
}

variable "common_tags" {
  type        = map(string)
  description = "Common tags to apply to all resources."
  default     = {}
}
