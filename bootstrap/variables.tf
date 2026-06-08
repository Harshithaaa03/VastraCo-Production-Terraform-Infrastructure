# ==============================================================================
# File: bootstrap/variables.tf
# Description: Input variables with validation, sensitive tags, and complex types.
# Concept: Advanced Variables, Validation, Types (String, Number, Boolean, List, Map, Object, Tuple, Set).
# ==============================================================================

# 1. String Type & Validation
# Concept: String variable with validation block.
# Best Practice: Always validate name syntax and lengths to prevent downstream AWS naming errors.
variable "aws_region" {
  type        = string
  description = "The target AWS Region for deployment."
  default     = "us-east-1"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]$", var.aws_region))
    error_message = "The aws_region variable must be a valid AWS region format (e.g., us-east-1)."
  }
}

variable "project" {
  type        = string
  description = "The name of the project."
  default     = "VastraCo"

  validation {
    condition     = length(var.project) > 1 && length(var.project) <= 20
    error_message = "Project name must be between 2 and 20 characters."
  }
}

variable "environment" {
  type        = string
  description = "Environment identifier for bootstrapping (typically bootstrap)."
  default     = "bootstrap"

  validation {
    condition     = contains(["bootstrap", "dev", "prod"], var.environment)
    error_message = "The environment must be one of: bootstrap, dev, prod."
  }
}

variable "owner" {
  type        = string
  description = "Owner of the infrastructure."
  default     = "Harshitha"
}

# 2. Sensitive Variable
# Concept: sensitive = true
# Best Practice: Protect operational emails or tokens from appearing in console plans/logs.
variable "admin_email" {
  type        = string
  description = "Operational email of the administrator (sensitive to prevent exposure in logs)."
  default     = "harshithasrinivask@gmail.com"
  sensitive   = true
}

# 3. Number Type
# Concept: Number variable with validation.
variable "state_retention_days" {
  type        = number
  description = "Number of days to retain S3 object versions before transitioning or deleting."
  default     = 90

  validation {
    condition     = var.state_retention_days >= 30
    error_message = "Retention period must be at least 30 days."
  }
}

# 4. Boolean Type
# Concept: Boolean flag for feature toggle.
variable "enable_bucket_encryption" {
  type        = bool
  description = "Flag to enable default bucket server-side encryption."
  default     = true
}

# 5. List Type
# Concept: List of strings.
variable "ip_whitelist" {
  type        = list(string)
  description = "Allowed list of CIDR blocks to interact with management endpoints (if restricted)."
  default     = ["0.0.0.0/0"]
}

# 6. Map Type
# Concept: Key-value map.
variable "additional_tags" {
  type        = map(string)
  description = "Additional metadata tags to apply to all resources."
  default = {
    BusinessUnit = "E-Commerce"
    CostCenter   = "VastraCo-Ops"
  }
}

# 7. Object Type
# Concept: Strict schema validation inside an object structure.
variable "db_lock_configuration" {
  type = object({
    read_capacity  = number
    write_capacity = number
    billing_mode   = string
  })
  description = "DynamoDB capacity and billing settings."
  default = {
    read_capacity  = 5
    write_capacity = 5
    billing_mode   = "PAY_PER_REQUEST"
  }

  validation {
    condition     = contains(["PROVISIONED", "PAY_PER_REQUEST"], var.db_lock_configuration.billing_mode)
    error_message = "Billing mode must be either PROVISIONED or PAY_PER_REQUEST."
  }
}

# 8. Tuple Type
# Concept: Ordered sequence of defined types.
variable "bootstrap_meta" {
  type        = tuple([string, number, bool])
  description = "Metadata tuple storing [ClusterID, RevisionIndex, IsActive]."
  default     = ["bootstrap-cluster", 1, true]
}

# 9. Set Type
# Concept: Unique list of elements where order does not matter.
variable "authorized_operators" {
  type        = set(string)
  description = "IAM usernames or roles authorized to manage the backend state."
  default     = ["Admin", "TerraformCICD"]
}
