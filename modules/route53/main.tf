# ==============================================================================
# File: modules/route53/main.tf
# Description: DNS Hosted Zone, ACM Certificates, and DNS records.
# Concepts: Route53, ACM, DNS validation, Provider Aliases.
# ==============================================================================

terraform {
  required_providers {
    aws = {
      source                = "hashicorp/aws"
      configuration_aliases = [aws.us_east_1]
    }
  }
}

locals {
  name_prefix = "${lower(var.project)}-${var.environment}"
}

# ==============================================================================
# ROUTE53 HOSTED ZONE
# ==============================================================================

# Concept Demonstrated: DNS Management
# Why: Manages the custom domain (vastraco.online) for the application.
resource "aws_route53_zone" "main" {
  name = var.domain_name

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-zone"
    }
  )
}

# ==============================================================================
# ACM CERTIFICATE (us-east-1 for CloudFront)
# ==============================================================================

# Concept Demonstrated: Provider Aliases
# Why: CloudFront requires ACM certificates to be in the us-east-1 region.
resource "aws_acm_certificate" "cert" {
  provider = aws.us_east_1

  domain_name               = var.domain_name
  subject_alternative_names = ["*.${var.domain_name}"]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-cert"
    }
  )
}

# ==============================================================================
# ACM DNS VALIDATION
# ==============================================================================

# Concept Demonstrated: Dynamic DNS Validation
# Why: Automates the creation of CNAME records required by ACM to prove domain ownership.
resource "aws_route53_record" "cert_validation" {
  for_each = {
    for dvo in aws_acm_certificate.cert.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = aws_route53_zone.main.zone_id
}

# Validates the certificate after DNS records are created
resource "aws_acm_certificate_validation" "cert" {
  provider = aws.us_east_1

  certificate_arn         = aws_acm_certificate.cert.arn
  validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
}


