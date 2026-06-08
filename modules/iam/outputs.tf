# ==============================================================================
# File: modules/iam/outputs.tf
# Description: Outputs from the IAM module.
# Concepts: Outputs, ARN references.
# ==============================================================================

# ---------------------------------------------------------------------------
# EC2 Role Outputs
# ---------------------------------------------------------------------------

output "ec2_role_arn" {
  value       = aws_iam_role.ec2_role.arn
  description = "The ARN of the EC2 IAM role."
}

output "ec2_role_name" {
  value       = aws_iam_role.ec2_role.name
  description = "The name of the EC2 IAM role."
}

output "ec2_instance_profile_name" {
  value       = aws_iam_instance_profile.ec2_profile.name
  description = "The name of the EC2 instance profile."
}

output "ec2_instance_profile_arn" {
  value       = aws_iam_instance_profile.ec2_profile.arn
  description = "The ARN of the EC2 instance profile."
}

# ---------------------------------------------------------------------------
# Lambda Role Outputs
# ---------------------------------------------------------------------------

output "lambda_role_arn" {
  value       = aws_iam_role.lambda_role.arn
  description = "The ARN of the Lambda tag enforcer IAM role."
}

output "lambda_role_name" {
  value       = aws_iam_role.lambda_role.name
  description = "The name of the Lambda tag enforcer IAM role."
}
