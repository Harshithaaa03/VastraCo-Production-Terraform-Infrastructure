# ==============================================================================
# File: outputs.tf (Root)
# Description: Root-level outputs exposing module values.
# Concept: Module output references, Sensitive outputs.
# ==============================================================================

# ---------------------------------------------------------------------------
# VPC Outputs (Phase 2)
# ---------------------------------------------------------------------------

output "vpc_id" {
  value       = module.vpc.vpc_id
  description = "The ID of the VPC."
}

output "vpc_cidr_block" {
  value       = module.vpc.vpc_cidr_block
  description = "The CIDR block of the VPC."
}

output "public_subnet_ids" {
  value       = module.vpc.public_subnet_ids
  description = "List of public subnet IDs."
}

output "private_app_subnet_ids" {
  value       = module.vpc.private_app_subnet_ids
  description = "List of private application subnet IDs."
}

output "private_db_subnet_ids" {
  value       = module.vpc.private_db_subnet_ids
  description = "List of private database subnet IDs."
}

output "availability_zones" {
  value       = module.vpc.availability_zones
  description = "List of Availability Zones used."
}

output "nat_gateway_ids" {
  value       = module.vpc.nat_gateway_ids
  description = "List of NAT Gateway IDs."
}

output "nat_eip_public_ips" {
  value       = module.vpc.nat_eip_public_ips
  description = "Public IP addresses of NAT Gateways."
}

# ---------------------------------------------------------------------------
# KMS Outputs (Phase 3)
# ---------------------------------------------------------------------------

output "kms_key_arns" {
  value       = module.kms.key_arns
  description = "Map of KMS key names to their ARNs."
}

# ---------------------------------------------------------------------------
# Secrets Manager Outputs (Phase 3)
# ---------------------------------------------------------------------------

output "secret_arns" {
  value       = module.secretsmanager.secret_arns
  description = "Map of secret names to their ARNs."
  sensitive   = true
}

# ---------------------------------------------------------------------------
# Security Group Outputs (Phase 3)
# ---------------------------------------------------------------------------

output "public_alb_sg_id" {
  value       = module.security.public_alb_sg_id
  description = "Security Group ID for the Public ALB."
}

output "internal_alb_sg_id" {
  value       = module.security.internal_alb_sg_id
  description = "Security Group ID for the Internal ALB."
}

output "frontend_ec2_sg_id" {
  value       = module.security.frontend_ec2_sg_id
  description = "Security Group ID for Frontend EC2."
}

output "backend_ec2_sg_id" {
  value       = module.security.backend_ec2_sg_id
  description = "Security Group ID for Backend EC2."
}

output "rds_sg_id" {
  value       = module.security.rds_sg_id
  description = "Security Group ID for RDS PostgreSQL."
}

# ---------------------------------------------------------------------------
# IAM Outputs (Phase 3)
# ---------------------------------------------------------------------------

output "ec2_instance_profile_name" {
  value       = module.iam.ec2_instance_profile_name
  description = "EC2 Instance Profile name."
}

output "lambda_role_arn" {
  value       = module.iam.lambda_role_arn
  description = "Lambda tag enforcer role ARN."
}

# ---------------------------------------------------------------------------
# EC2 Compute Outputs (Phase 4)
# ---------------------------------------------------------------------------

output "frontend_launch_template_id" {
  value       = module.ec2.frontend_launch_template_id
  description = "ID of the frontend Launch Template."
}

output "backend_a_launch_template_id" {
  value       = module.ec2.backend_a_launch_template_id
  description = "ID of the Backend A Launch Template."
}

output "backend_b_launch_template_id" {
  value       = module.ec2.backend_b_launch_template_id
  description = "ID of the Backend B Launch Template."
}

output "frontend_asg_name" {
  value       = module.ec2.frontend_asg_name
  description = "Name of the frontend Auto Scaling Group."
}

output "backend_a_asg_name" {
  value       = module.ec2.backend_a_asg_name
  description = "Name of Backend A Auto Scaling Group."
}

output "backend_b_asg_name" {
  value       = module.ec2.backend_b_asg_name
  description = "Name of Backend B Auto Scaling Group."
}

# ==============================================================================
# PHASE 5: LOAD BALANCER OUTPUTS
# ==============================================================================

output "public_alb_dns" {
  value       = module.alb.public_alb_dns_name
  description = "DNS name of the Public Application Load Balancer."
}

output "internal_alb_dns" {
  value       = module.alb.internal_alb_dns_name
  description = "DNS name of the Internal Application Load Balancer."
}

# ==============================================================================
# PHASE 6: DATABASE OUTPUTS
# ==============================================================================

output "db_address" {
  value       = module.rds.db_address
  description = "The DNS address of the RDS PostgreSQL instance."
}

# ==============================================================================
# PHASE 7 & 8: DNS, ACM, AND CDN OUTPUTS
# ==============================================================================

output "hosted_zone_id" {
  value       = module.route53.zone_id
  description = "The ID of the Route53 Hosted Zone."
}

output "name_servers" {
  value       = module.route53.name_servers
  description = "The authoritative name servers for the Route53 Hosted Zone."
}

output "acm_certificate_arn" {
  value       = module.route53.certificate_arn
  description = "The ARN of the validated ACM Certificate."
}

output "cloudfront_domain_name" {
  value       = module.cloudfront.cloudfront_domain_name
  description = "The domain name of the CloudFront distribution."
}

# ==============================================================================
# PHASE 9 & 10: MONITORING & AUTOMATION OUTPUTS
# ==============================================================================

output "dashboard_arn" {
  value       = module.monitoring.dashboard_arn
  description = "The ARN of the CloudWatch Dashboard."
}

output "sns_topic_arn" {
  value       = module.automation.sns_topic_arn
  description = "The ARN of the SNS Topic for CloudWatch Alarms."
}

output "sqs_queue_arn" {
  value       = module.automation.sqs_queue_arn
  description = "The ARN of the SQS Queue receiving SNS alerts."
}

output "auto_tagging_lambda" {
  value       = module.automation.lambda_function_name
  description = "The name of the Auto-Tagging Lambda function."
}
