# ==============================================================================
# File: modules/alb/outputs.tf
# Description: Outputs from the Application Load Balancer module.
# Concepts: Outputs.
# ==============================================================================

output "public_alb_dns_name" {
  value       = aws_lb.public.dns_name
  description = "The DNS name of the public Application Load Balancer."
}

output "public_alb_zone_id" {
  value       = aws_lb.public.zone_id
  description = "The canonical hosted zone ID of the public load balancer."
}

output "public_alb_arn" {
  value       = aws_lb.public.arn
  description = "The ARN of the public Application Load Balancer."
}

output "internal_alb_dns_name" {
  value       = aws_lb.internal.dns_name
  description = "The DNS name of the internal Application Load Balancer."
}

output "internal_alb_zone_id" {
  value       = aws_lb.internal.zone_id
  description = "The canonical hosted zone ID of the internal load balancer."
}

output "internal_alb_arn" {
  value       = aws_lb.internal.arn
  description = "The ARN of the internal Application Load Balancer."
}

output "public_alb_arn_suffix" {
  value       = aws_lb.public.arn_suffix
  description = "The ARN suffix of the public Application Load Balancer, used for CloudWatch."
}

output "internal_alb_arn_suffix" {
  value       = aws_lb.internal.arn_suffix
  description = "The ARN suffix of the internal Application Load Balancer, used for CloudWatch."
}

output "frontend_tg_arn" {
  value       = aws_lb_target_group.frontend.arn
  description = "The ARN of the frontend Target Group."
}

output "user_tg_arn" {
  value       = aws_lb_target_group.user.arn
  description = "The ARN of the user service Target Group."
}

output "product_tg_arn" {
  value       = aws_lb_target_group.product.arn
  description = "The ARN of the product service Target Group."
}

output "order_tg_arn" {
  value       = aws_lb_target_group.order.arn
  description = "The ARN of the order service Target Group."
}
