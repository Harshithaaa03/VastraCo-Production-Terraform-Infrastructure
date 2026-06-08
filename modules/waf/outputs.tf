# ==============================================================================
# File: modules/waf/outputs.tf
# Description: Outputs for the WAF module.
# ==============================================================================

output "web_acl_arn" {
  value       = aws_wafv2_web_acl.cloudfront.arn
  description = "The ARN of the WAFv2 Web ACL for CloudFront."
}
