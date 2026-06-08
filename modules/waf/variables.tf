# ==============================================================================
# File: modules/waf/variables.tf
# Description: Input variables for the WAF module.
# ==============================================================================

variable "project" {
  type        = string
  description = "Project name used in resource naming."
}

variable "environment" {
  type        = string
  description = "Environment name derived from terraform.workspace."
}

variable "common_tags" {
  type        = map(string)
  description = "Common tags to apply to all resources."
  default     = {}
}
