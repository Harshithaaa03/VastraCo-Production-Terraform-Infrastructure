# ==============================================================================
# File: modules/monitoring/variables.tf
# Description: Input variables for the Monitoring module.
# ==============================================================================

variable "project" {
  type        = string
  description = "Project name used in resource naming."
}

variable "environment" {
  type        = string
  description = "Environment name derived from terraform.workspace."
}

variable "frontend_asg_name" {
  type        = string
  description = "Name of the Frontend ASG."
}

variable "backend_a_asg_name" {
  type        = string
  description = "Name of Backend A ASG."
}

variable "backend_b_asg_name" {
  type        = string
  description = "Name of Backend B ASG."
}

variable "public_alb_arn_suffix" {
  type        = string
  description = "ARN suffix of the Public ALB."
}

variable "internal_alb_arn_suffix" {
  type        = string
  description = "ARN suffix of the Internal ALB."
}

variable "rds_db_identifier" {
  type        = string
  description = "Identifier of the RDS Database."
}

variable "sns_topic_arn" {
  type        = string
  description = "ARN of the SNS topic for alarms."
  default     = ""
}

variable "common_tags" {
  type        = map(string)
  description = "Common tags to apply to all resources."
  default     = {}
}
