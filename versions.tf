# ==============================================================================
# File: versions.tf (Root)
# Description: Root-level Terraform and AWS provider version constraints.
# Concept: Root provider constraints matching modular requirements.
# ==============================================================================

terraform {
  # Enforce Terraform version compatibility
  required_version = ">= 1.5.0"

  # AWS Provider version specification
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
