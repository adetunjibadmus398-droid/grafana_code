#------------------------------------------------------------------------------
# Provider Configuration
#------------------------------------------------------------------------------
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}

#------------------------------------------------------------------------------
# Locals
#------------------------------------------------------------------------------
locals {
  name_prefix = "ll-${var.environment}-${var.project_name}"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    Owner       = var.owner
    CostCenter  = var.cost_center
  }
}

#------------------------------------------------------------------------------
# ACM Certificate (must be us-east-1 for CloudFront)
# DNS validation records must be created manually in DigitalOcean
#------------------------------------------------------------------------------
resource "aws_acm_certificate" "download" {
  domain_name       = var.domain_name
  validation_method = "DNS"

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-dl-cert"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# NOTE: Since DNS is hosted on DigitalOcean, validation cannot be automated.
# After terraform apply, run:
#   terraform output acm_validation_records
# Then add the CNAME records to DigitalOcean DNS manually.
# Once validated, re-run terraform apply to complete CloudFront setup.

resource "aws_acm_certificate_validation" "download" {
  certificate_arn = aws_acm_certificate.download.arn

  timeouts {
    create = "30m"
  }
}

#------------------------------------------------------------------------------
# S3 Bucket - Private (CloudFront OAC access only)
#------------------------------------------------------------------------------
resource "aws_s3_bucket" "downloads" {
  bucket = var.bucket_name

  tags = merge(local.common_tags, {
    Name = var.bucket_name
  })
}

resource "aws_s3_bucket_versioning" "downloads" {
  bucket = aws_s3_bucket.downloads.id

  versioning_configuration {
    status = var.enable_versioning ? "Enabled" : "Disabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "downloads" {
  bucket = aws_s3_bucket.downloads.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "downloads" {
  bucket = aws_s3_bucket.downloads.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Bucket policy - Allow CloudFront OAC only
resource "aws_s3_bucket_policy" "downloads" {
  bucket = aws_s3_bucket.downloads.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCloudFrontOAC"
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.downloads.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.downloads.arn
          }
        }
      }
    ]
  })
}

# Optional: CORS configuration for browser-based downloads
resource "aws_s3_bucket_cors_configuration" "downloads" {
  bucket = aws_s3_bucket.downloads.id

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["GET", "HEAD"]
    allowed_origins = ["https://${var.domain_name}"]
    max_age_seconds = 3600
  }
}

#------------------------------------------------------------------------------
# CloudFront Origin Access Control (OAC)
#------------------------------------------------------------------------------
resource "aws_cloudfront_origin_access_control" "downloads" {
  name                              = "${local.name_prefix}-dl-oac"
  description                       = "OAC for ${var.domain_name}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

#------------------------------------------------------------------------------
# CloudFront Distribution
#------------------------------------------------------------------------------
resource "aws_cloudfront_distribution" "downloads" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "${local.name_prefix} download site (${var.domain_name})"
  default_root_object = "index.html"
  price_class         = "PriceClass_100" # US, Canada, Europe (cheapest)
  aliases             = [var.domain_name]

  origin {
    domain_name              = aws_s3_bucket.downloads.bucket_regional_domain_name
    origin_id                = "S3-${var.bucket_name}"
    origin_access_control_id = aws_cloudfront_origin_access_control.downloads.id
  }

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${var.bucket_name}"
    viewer_protocol_policy = "redirect-to-https"
    compress               = true

    # Use managed CachingOptimized policy
    cache_policy_id = "658327ea-f89d-4fab-a63d-7e88639e58f6"

    # Use managed CORS-S3Origin response headers policy
    response_headers_policy_id = "60669652-455b-4ae9-85a4-c4c02393f86c"
  }

  # Custom error page - return 404 cleanly
  custom_error_response {
    error_code            = 403
    response_code         = 404
    response_page_path    = "/404.html"
    error_caching_min_ttl = 60
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate_validation.download.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-dl-cdn"
  })
}

#------------------------------------------------------------------------------
# Optional: Upload a simple 404 page
#------------------------------------------------------------------------------
resource "aws_s3_object" "error_page" {
  bucket       = aws_s3_bucket.downloads.id
  key          = "404.html"
  content      = "<html><body><h1>404 - File Not Found</h1><p>The requested file does not exist.</p></body></html>"
  content_type = "text/html"

  tags = local.common_tags
}
