# ==============================================================================
# File: modules/iam/variables.tf
# Description: Input variables for the IAM module.
# Concepts: Variables, Lists, Sensitive variables.
# ==============================================================================

variable "project" {
  type        = string
  description = "Project name used in resource naming."
}

variable "environment" {
  type        = string
  description = "Environment name derived from terraform.workspace."
}

variable "secrets_arns" {
  type        = list(string)
  description = "List of Secrets Manager secret ARNs that EC2 instances can read."
  default     = []
  sensitive   = true
}

variable "kms_key_arns" {
  type        = list(string)
  description = "List of KMS key ARNs that EC2 instances can use for decryption."
  default     = []
}

variable "common_tags" {
  type        = map(string)
  description = "Common tags to apply to all resources."
  default     = {}
}
