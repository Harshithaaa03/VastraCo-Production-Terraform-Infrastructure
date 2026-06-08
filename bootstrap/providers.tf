# ==============================================================================
# File: bootstrap/providers.tf
# Description: Configuration for the AWS Provider.
# Concept: Provider configuration and Provider Default Tags.
# ==============================================================================

# Concept Demonstrated: provider block with default_tags and terraform.workspace
# Best Practice: Ensure all resources created by this provider are automatically
# tagged with the correct Project, Environment (Workspace), Owner, and Manager.
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project
      Environment = terraform.workspace
      Owner       = var.owner
      ManagedBy   = "Terraform"
    }
  }
}
