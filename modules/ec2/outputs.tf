# ==============================================================================
# File: modules/ec2/outputs.tf
# Description: Outputs from the EC2 compute module.
# Concepts: Outputs.
# ==============================================================================

output "frontend_launch_template_id" {
  value       = aws_launch_template.frontend.id
  description = "The ID of the frontend Launch Template."
}

output "frontend_launch_template_latest_version" {
  value       = aws_launch_template.frontend.latest_version
  description = "The latest version of the frontend Launch Template."
}

output "backend_a_launch_template_id" {
  value       = aws_launch_template.backend_a.id
  description = "The ID of the Backend A Launch Template."
}

output "backend_b_launch_template_id" {
  value       = aws_launch_template.backend_b.id
  description = "The ID of the Backend B Launch Template."
}

output "frontend_asg_id" {
  value       = aws_autoscaling_group.frontend.id
  description = "The ID of the frontend Auto Scaling Group."
}

output "frontend_asg_name" {
  value       = aws_autoscaling_group.frontend.name
  description = "The name of the frontend Auto Scaling Group."
}

output "frontend_asg_arn" {
  value       = aws_autoscaling_group.frontend.arn
  description = "The ARN of the frontend Auto Scaling Group."
}

output "backend_a_asg_id" {
  value       = aws_autoscaling_group.backend_a.id
  description = "The ID of Backend A Auto Scaling Group."
}

output "backend_b_asg_id" {
  value       = aws_autoscaling_group.backend_b.id
  description = "The ID of Backend B Auto Scaling Group."
}

output "backend_a_asg_name" {
  value       = aws_autoscaling_group.backend_a.name
  description = "The name of Backend A Auto Scaling Group."
}

output "backend_b_asg_name" {
  value       = aws_autoscaling_group.backend_b.name
  description = "The name of Backend B Auto Scaling Group."
}

output "backend_a_asg_arn" {
  value       = aws_autoscaling_group.backend_a.arn
  description = "The ARN of Backend A Auto Scaling Group."
}

output "backend_b_asg_arn" {
  value       = aws_autoscaling_group.backend_b.arn
  description = "The ARN of Backend B Auto Scaling Group."
}
