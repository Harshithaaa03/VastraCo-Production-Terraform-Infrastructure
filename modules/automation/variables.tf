# ==============================================================================
# File: modules/automation/variables.tf
# Description: Input variables for the Automation module.
# ==============================================================================

variable "project" {
  type        = string
  description = "Project name used in resource naming."
}

variable "environment" {
  type        = string
  description = "Environment name derived from terraform.workspace."
}

variable "alert_email" {
  type        = string
  description = "Email address for SNS CloudWatch Alarm subscriptions."
  default     = "alerts@vastraco.online"
}

variable "common_tags" {
  type        = map(string)
  description = "Common tags to apply to all resources."
  default     = {}
}
