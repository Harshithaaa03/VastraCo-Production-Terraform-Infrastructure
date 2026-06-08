# ==============================================================================
# File: variables.tf (Root)
# Description: Global input variables for the root module.
# Concept: Global inputs and parameterization.
# ==============================================================================

variable "aws_region" {
  type        = string
  description = "The target AWS Region for all resources."
  default     = "us-east-1"
}

variable "project" {
  type        = string
  description = "The project name."
  default     = "VastraCo"
}
