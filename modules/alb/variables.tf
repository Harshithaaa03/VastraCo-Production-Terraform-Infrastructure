# ==============================================================================
# File: modules/alb/variables.tf
# Description: Input variables for the Application Load Balancer module.
# Concepts: Variables, Types, Default values.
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
  description = "The ID of the VPC where load balancers will be deployed."
}

variable "public_subnet_ids" {
  type        = list(string)
  description = "List of public subnet IDs for the Public ALB."
}

variable "private_app_subnet_ids" {
  type        = list(string)
  description = "List of private application subnet IDs for the Internal ALB."
}

variable "public_alb_sg_id" {
  type        = string
  description = "Security Group ID for the Public ALB."
}

variable "internal_alb_sg_id" {
  type        = string
  description = "Security Group ID for the Internal ALB."
}

variable "common_tags" {
  type        = map(string)
  description = "Common tags to apply to all resources."
  default     = {}
}
