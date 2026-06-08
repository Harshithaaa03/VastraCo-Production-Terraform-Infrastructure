# ==============================================================================
# File: modules/security/variables.tf
# Description: Input variables for Security Groups module.
# Concepts: Variables, Object types, Lists.
# ==============================================================================

variable "project" {
  type        = string
  description = "Project name used in resource naming."
}

variable "environment" {
  type        = string
  description = "Environment name derived from terraform.workspace."
}

variable "vpc_id" {
  type        = string
  description = "VPC ID where security groups will be created."
}

variable "vpc_cidr" {
  type        = string
  description = "VPC CIDR block for internal traffic rules."
}

variable "common_tags" {
  type        = map(string)
  description = "Common tags to apply to all resources."
  default     = {}
}
