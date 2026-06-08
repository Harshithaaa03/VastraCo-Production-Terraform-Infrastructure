# ==============================================================================
# File: modules/vpc/variables.tf
# Description: Input variables for the VPC networking module.
# Concepts: Variables, Validation, Object Types, Lists, Boolean, Number.
# ==============================================================================

# ---------------------------------------------------------------------------
# Core Project Variables
# ---------------------------------------------------------------------------

variable "project" {
  type        = string
  description = "Project name used in resource naming."
  default     = "VastraCo"

  validation {
    condition     = length(var.project) > 1 && length(var.project) <= 20
    error_message = "Project name must be between 2 and 20 characters."
  }
}

variable "environment" {
  type        = string
  description = "Environment name derived from terraform.workspace."

  validation {
    condition     = contains(["dev", "prod", "default"], var.environment)
    error_message = "Environment must be one of: dev, prod, default."
  }
}

# ---------------------------------------------------------------------------
# VPC Configuration
# ---------------------------------------------------------------------------

# Concept Demonstrated: String variable with CIDR validation
# Why: Ensures VPC CIDR is a valid IPv4 block before any API calls are made.
variable "vpc_cidr" {
  type        = string
  description = "The IPv4 CIDR block for the VPC."
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "The vpc_cidr must be a valid IPv4 CIDR block."
  }
}

# Concept Demonstrated: List(string) variable with length validation
# Why: Defines public subnet CIDRs — must match the number of AZs (2).
variable "public_subnet_cidrs" {
  type        = list(string)
  description = "CIDR blocks for public subnets (one per AZ)."
  default     = ["10.0.1.0/24", "10.0.2.0/24"]

  validation {
    condition     = length(var.public_subnet_cidrs) == 2
    error_message = "Exactly 2 public subnet CIDRs are required for Multi-AZ."
  }
}

# Concept Demonstrated: List(string) variable
# Why: Defines private application subnets where backend EC2 instances reside.
variable "private_app_cidrs" {
  type        = list(string)
  description = "CIDR blocks for private application subnets (one per AZ)."
  default     = ["10.0.11.0/24", "10.0.12.0/24"]

  validation {
    condition     = length(var.private_app_cidrs) == 2
    error_message = "Exactly 2 private app subnet CIDRs are required for Multi-AZ."
  }
}

# Concept Demonstrated: List(string) variable
# Why: Defines private database subnets where RDS instances reside.
variable "private_db_cidrs" {
  type        = list(string)
  description = "CIDR blocks for private database subnets (one per AZ)."
  default     = ["10.0.21.0/24", "10.0.22.0/24"]

  validation {
    condition     = length(var.private_db_cidrs) == 2
    error_message = "Exactly 2 private DB subnet CIDRs are required for Multi-AZ."
  }
}

# ---------------------------------------------------------------------------
# Feature Flags
# ---------------------------------------------------------------------------

# Concept Demonstrated: Boolean variable
# Why: Controls whether DNS support and hostnames are enabled in the VPC.
# Production Use Case: Required for private hosted zones and service discovery.
variable "enable_dns_support" {
  type        = bool
  description = "Enable DNS resolution support in the VPC."
  default     = true
}

variable "enable_dns_hostnames" {
  type        = bool
  description = "Enable DNS hostnames in the VPC."
  default     = true
}

# Concept Demonstrated: Number variable with validation
# Why: Controls how many NAT Gateways to create.
# Production Use Case: Use 1 for dev/staging (cost optimization), 2 for production HA.
variable "nat_gateway_count" {
  type        = number
  description = "Number of NAT Gateways to create. Use 1 for cost optimization, 2 for HA."
  default     = 1

  validation {
    condition     = var.nat_gateway_count >= 1 && var.nat_gateway_count <= 2
    error_message = "NAT Gateway count must be 1 (cost-optimized) or 2 (high-availability)."
  }
}

# ---------------------------------------------------------------------------
# Tags
# ---------------------------------------------------------------------------

variable "common_tags" {
  type        = map(string)
  description = "Common tags to apply to all resources in this module."
  default     = {}
}
