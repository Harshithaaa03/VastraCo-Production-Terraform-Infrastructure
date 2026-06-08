# ==============================================================================
# File: modules/rds/variables.tf
# Description: Input variables for the RDS database module.
# ==============================================================================

variable "project" {
  type        = string
  description = "Project name used in resource naming."
}

variable "environment" {
  type        = string
  description = "Environment name derived from terraform.workspace."
}

variable "private_db_subnet_ids" {
  type        = list(string)
  description = "List of private database subnet IDs for the RDS subnet group."
}

variable "db_sg_id" {
  type        = string
  description = "Security Group ID for the RDS instance."
}

variable "master_username" {
  type        = string
  description = "Master username for the RDS instance."
  default     = "postgres"
}

variable "instance_class" {
  type        = string
  description = "Instance class for the RDS instance."
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  type        = number
  description = "Allocated storage in GB for the RDS instance."
  default     = 20
}

variable "common_tags" {
  type        = map(string)
  description = "Common tags to apply to all resources."
  default     = {}
}
