# ==============================================================================
# File: bootstrap/versions.tf
# Description: Version constraints for Terraform and AWS provider.
# Concept: Provider requirements and version constraints.
# ==============================================================================

terraform {
  # Concept Demonstrated: required_version
  # Ensures that only compatible Terraform versions (>= 1.5.0) are used.
  required_version = ">= 1.5.0"

  # Concept Demonstrated: required_providers
  # Defines the source and version constraint of the AWS provider.
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
