# ==============================================================================
# File: backend.tf (Root)
# Description: Configuration for Remote State storage in S3 and Locking in DynamoDB.
# Concept: Partial Backend configuration to prevent hardcoding.
# ==============================================================================

terraform {
  # Concept Demonstrated: Partial Backend Configuration
  # Note: Standard Terraform backend blocks do not allow variables, locals,
  # or data source interpolations directly. To achieve a dynamic and portable
  # bucket configuration, we leave the bucket and dynamodb_table parameters
  # blank. These parameters are injected dynamically during initialization:
  #
  # terraform init \
  #   -backend-config="bucket=vastraco-dev-state-<account-id>-us-east-1" \
  #   -backend-config="dynamodb_table=vastraco-dev-locks"
  backend "s3" {
    key     = "terraform.tfstate" # Correction 1: Standardized key for clean workspaces paths
    region  = "us-east-1"
    encrypt = true
  }
}
