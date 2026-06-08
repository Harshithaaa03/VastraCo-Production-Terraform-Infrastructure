# ==============================================================================
# File: modules/security/outputs.tf
# Description: Security Group ID outputs.
# Concepts: Outputs.
# ==============================================================================

output "public_alb_sg_id" {
  value       = aws_security_group.public_alb.id
  description = "Security Group ID for the Public ALB."
}

output "internal_alb_sg_id" {
  value       = aws_security_group.internal_alb.id
  description = "Security Group ID for the Internal ALB."
}

output "frontend_ec2_sg_id" {
  value       = aws_security_group.frontend_ec2.id
  description = "Security Group ID for Frontend EC2 instances."
}

output "backend_ec2_sg_id" {
  value       = aws_security_group.backend_ec2.id
  description = "Security Group ID for Backend EC2 instances."
}

output "rds_sg_id" {
  value       = aws_security_group.rds.id
  description = "Security Group ID for RDS PostgreSQL."
}
