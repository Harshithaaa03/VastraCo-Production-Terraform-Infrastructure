# ==============================================================================
# File: modules/cloudfront/main.tf
# Description: CloudFront Distribution for static assets and dynamic routing.
# Concepts: CloudFront, S3 Origin, ALB Origin, Cache Behaviors.
# ==============================================================================

locals {
  name_prefix   = "${lower(var.project)}-${var.environment}"
  s3_origin_id  = "${local.name_prefix}-s3-origin"
  alb_origin_id = "${local.name_prefix}-alb-origin"
}

# ==============================================================================
# S3 BUCKET FOR STATIC ASSETS
# ==============================================================================

resource "aws_s3_bucket" "static_assets" {
  bucket        = "${local.name_prefix}-static-assets"
  force_destroy = true

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-static-assets"
    }
  )
}

resource "aws_cloudfront_origin_access_control" "default" {
  name                              = "${local.name_prefix}-oac"
  description                       = "OAC for CloudFront to access S3 static assets"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_s3_bucket_policy" "static_assets" {
  bucket = aws_s3_bucket.static_assets.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCloudFrontServicePrincipal"
        Effect    = "Allow"
        Principal = { Service = "cloudfront.amazonaws.com" }
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.static_assets.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.cdn.arn
          }
        }
      }
    ]
  })
}

# ==============================================================================
# CLOUDFRONT DISTRIBUTION
# ==============================================================================

resource "aws_cloudfront_distribution" "cdn" {
  enabled         = true
  is_ipv6_enabled = true
  comment         = "CloudFront CDN for VastraCo"
  aliases         = ["cdn.${var.domain_name}", var.domain_name]
  web_acl_id      = var.waf_web_acl_arn
  price_class     = "PriceClass_100" # Use PriceClass_100 for cost savings (NA/EU only)

  # Origin 1: S3 Bucket (Static Assets)
  origin {
    domain_name              = aws_s3_bucket.static_assets.bucket_regional_domain_name
    origin_id                = local.s3_origin_id
    origin_access_control_id = aws_cloudfront_origin_access_control.default.id
  }

  # Origin 2: Public ALB (Dynamic APIs)
  origin {
    domain_name = var.public_alb_dns_name
    origin_id   = local.alb_origin_id

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only" # Backend is internally HTTP behind ALB
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  # Default Cache Behavior: Serve static files from S3
  default_cache_behavior {
    allowed_methods  = ["GET", "HEAD"]
    cached_methods   = ["GET", "HEAD"]
    target_origin_id = local.s3_origin_id

    forwarded_values {
      query_string = false
      cookies { forward = "none" }
    }

    viewer_protocol_policy = "redirect-to-https"
    min_ttl                = 0
    default_ttl            = 3600
    max_ttl                = 86400
  }

  # Ordered Cache Behavior: Pass /api/* requests to Public ALB dynamically
  ordered_cache_behavior {
    path_pattern     = "/api/*"
    allowed_methods  = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods   = ["GET", "HEAD"]
    target_origin_id = local.alb_origin_id

    forwarded_values {
      query_string = true
      headers      = ["Authorization", "Host"]
      cookies { forward = "all" }
    }

    viewer_protocol_policy = "https-only"
    min_ttl                = 0
    default_ttl            = 0
    max_ttl                = 0
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = var.acm_certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  tags = var.common_tags
}

# ==============================================================================
# CDN DNS RECORD
# ==============================================================================

resource "aws_route53_record" "cdn" {
  zone_id = var.zone_id
  name    = "cdn.${var.domain_name}"
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.cdn.domain_name
    zone_id                = aws_cloudfront_distribution.cdn.hosted_zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_record" "apex" {
  zone_id = var.zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.cdn.domain_name
    zone_id                = aws_cloudfront_distribution.cdn.hosted_zone_id
    evaluate_target_health = false
  }
}
