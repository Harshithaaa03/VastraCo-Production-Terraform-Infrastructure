# ==============================================================================
# File: modules/secretsmanager/variables.tf
# Description: Input variables for the Secrets Manager module.
# Concepts: Variables, Sensitive, Map of Objects.
# ==============================================================================

variable "project" {
  type        = string
  description = "Project name used in resource naming."
}

variable "environment" {
  type        = string
  description = "Environment name derived from terraform.workspace."
}

variable "kms_key_arn" {
  type        = string
  description = "ARN of the KMS key used to encrypt secrets."
}

# Concept Demonstrated: Sensitive map of objects
# Why: Credential values must never appear in plan output or state logs.
# Production Use Case: Each service has its own DB user and password stored
#   as a separate secret, following the principle of least privilege.
variable "secrets" {
  type = map(object({
    description  = string
    secret_value = map(string)
  }))
  description = "Map of secret configurations to create in Secrets Manager."
}

variable "common_tags" {
  type        = map(string)
  description = "Common tags to apply to all resources."
  default     = {}
}
