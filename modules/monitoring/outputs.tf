# ==============================================================================
# File: modules/monitoring/outputs.tf
# Description: Outputs for the Monitoring module.
# ==============================================================================

output "dashboard_arn" {
  value       = aws_cloudwatch_dashboard.main.dashboard_arn
  description = "The ARN of the CloudWatch Dashboard."
}
