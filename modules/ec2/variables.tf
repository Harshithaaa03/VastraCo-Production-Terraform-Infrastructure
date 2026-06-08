# ==============================================================================
# File: modules/ec2/variables.tf
# Description: Input variables for the EC2 compute module.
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

variable "public_subnet_ids" {
  type        = list(string)
  description = "List of public subnet IDs for the frontend Auto Scaling Group."
}

variable "private_app_subnet_ids" {
  type        = list(string)
  description = "List of private application subnet IDs for the backend Auto Scaling Group."
}

variable "frontend_sg_id" {
  type        = string
  description = "Security Group ID for Frontend EC2 instances."
}

variable "backend_sg_id" {
  type        = string
  description = "Security Group ID for Backend EC2 instances."
}

variable "instance_profile_name" {
  type        = string
  description = "Name of the IAM Instance Profile to attach to instances."
}

variable "user_db_secret_arn" {
  type        = string
  description = "ARN of the Secrets Manager secret containing User service DB credentials."
}

variable "product_db_secret_arn" {
  type        = string
  description = "ARN of the Secrets Manager secret containing Product service DB credentials."
}

variable "order_db_secret_arn" {
  type        = string
  description = "ARN of the Secrets Manager secret containing Order service DB credentials."
}

variable "jwt_secret_arn" {
  type        = string
  description = "ARN of the Secrets Manager secret containing JWT signing secret."
}

variable "db_host" {
  type        = string
  description = "RDS Database endpoint. Passed to user data. Defaults to dummy value before DB phase."
  default     = "localhost"
}

variable "internal_alb_dns" {
  type        = string
  description = "Internal ALB DNS name. Passed to frontend Nginx config. Defaults to dummy value before ALB phase."
  default     = "localhost"
}

variable "frontend_instance_type" {
  type        = string
  description = "Instance type for frontend EC2 instances."
  default     = "t3.micro"
}

variable "backend_instance_type" {
  type        = string
  description = "Instance type for backend EC2 instances."
  default     = "t3.micro"
}

variable "frontend_min_size" {
  type        = number
  description = "Minimum size of frontend Auto Scaling Group."
  default     = 1
}

variable "frontend_max_size" {
  type        = number
  description = "Maximum size of frontend Auto Scaling Group."
  default     = 3
}

variable "frontend_desired_capacity" {
  type        = number
  description = "Desired capacity of frontend Auto Scaling Group."
  default     = 1
}

variable "backend_min_size" {
  type        = number
  description = "Minimum size of backend Auto Scaling Group."
  default     = 1
}

variable "backend_max_size" {
  type        = number
  description = "Maximum size of backend Auto Scaling Group."
  default     = 3
}

variable "backend_desired_capacity" {
  type        = number
  description = "Desired capacity of backend Auto Scaling Group."
  default     = 1
}

variable "common_tags" {
  type        = map(string)
  description = "Common tags to apply to all resources."
  default     = {}
}

variable "frontend_tg_arn" {
  type        = string
  description = "ARN of the frontend Target Group."
}

variable "user_tg_arn" {
  type        = string
  description = "ARN of the user Target Group."
}

variable "product_tg_arn" {
  type        = string
  description = "ARN of the product Target Group."
}

variable "order_tg_arn" {
  type        = string
  description = "ARN of the order Target Group."
}
