# ==============================================================================
# File: modules/cloudfront/variables.tf
# Description: Input variables for the CloudFront module.
# ==============================================================================

variable "project" {
  type        = string
  description = "Project name used in resource naming."
}

variable "environment" {
  type        = string
  description = "Environment name derived from terraform.workspace."
}

variable "domain_name" {
  type        = string
  description = "The CDN domain name (e.g. cdn.vastraco.online)."
}

variable "acm_certificate_arn" {
  type        = string
  description = "ARN of the ACM certificate for CloudFront."
}

variable "public_alb_dns_name" {
  type        = string
  description = "DNS name of the Public ALB to serve as the dynamic origin."
}

variable "waf_web_acl_arn" {
  type        = string
  description = "ARN of the WAFv2 Web ACL to associate with CloudFront."
}

variable "common_tags" {
  type        = map(string)
  description = "Common tags to apply to all resources."
  default     = {}
}

variable "zone_id" {
  type        = string
  description = "The Route53 Hosted Zone ID to create the CDN alias record in."
}
