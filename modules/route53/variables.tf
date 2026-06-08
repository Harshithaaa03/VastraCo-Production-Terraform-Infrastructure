# ==============================================================================
# File: modules/route53/variables.tf
# Description: Input variables for the Route53 and ACM module.
# ==============================================================================

variable "project" {
  type        = string
  description = "Project name used in resource naming."
}

variable "environment" {
  type        = string
  description = "Environment name derived from terraform.workspace."
}

variable "domain_name" {
  type        = string
  description = "The primary domain name (e.g. vastraco.online)."
}



variable "common_tags" {
  type        = map(string)
  description = "Common tags to apply to all resources."
  default     = {}
}
