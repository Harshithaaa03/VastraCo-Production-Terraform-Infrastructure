# ==============================================================================
# File: providers.tf (Root)
# Description: Configuration for AWS Provider and default resource tagging.
# Concept: Provider blocks and Provider Default Tags.
# ==============================================================================

# Concept Demonstrated: Provider block with default_tags
# Best Practice: Define common tags at the provider level. Any resource supported
# by the provider will inherit these tags automatically, reducing boilerplate.
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "VastraCo"
      Environment = terraform.workspace
      Owner       = "Harshitha"
      ManagedBy   = "Terraform"
    }
  }
}

# Concept Demonstrated: Provider Aliases
# Why: AWS Certificate Manager (ACM) certificates for CloudFront must be
#      provisioned in the us-east-1 region, regardless of where the main
#      infrastructure is deployed. We create an explicit aliased provider.
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"

  default_tags {
    tags = {
      Project     = "VastraCo"
      Environment = terraform.workspace
      Owner       = "Harshitha"
      ManagedBy   = "Terraform"
    }
  }
}
