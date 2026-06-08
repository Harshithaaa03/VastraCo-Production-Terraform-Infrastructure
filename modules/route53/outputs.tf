# ==============================================================================
# File: modules/route53/outputs.tf
# Description: Outputs for the Route53 and ACM module.
# ==============================================================================

output "zone_id" {
  value       = aws_route53_zone.main.zone_id
  description = "The ID of the Route53 Hosted Zone."
}

output "certificate_arn" {
  value       = aws_acm_certificate_validation.cert.certificate_arn
  description = "The ARN of the validated ACM Certificate."
}

output "name_servers" {
  value       = aws_route53_zone.main.name_servers
  description = "The authoritative name servers for the Route53 Hosted Zone."
}
