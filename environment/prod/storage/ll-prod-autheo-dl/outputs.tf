#------------------------------------------------------------------------------
# ACM Certificate Outputs
#------------------------------------------------------------------------------
output "acm_certificate_arn" {
  description = "ARN of the ACM certificate"
  value       = aws_acm_certificate.download.arn
}

output "acm_certificate_status" {
  description = "Status of the ACM certificate"
  value       = aws_acm_certificate.download.status
}

# CRITICAL: Use these to create DNS validation records in DigitalOcean
output "acm_validation_records" {
  description = "DNS validation records to add in DigitalOcean"
  value = {
    for dvo in aws_acm_certificate.download.domain_validation_options : dvo.domain_name => {
      name  = dvo.resource_record_name
      type  = dvo.resource_record_type
      value = dvo.resource_record_value
    }
  }
}

#------------------------------------------------------------------------------
# S3 Bucket Outputs
#------------------------------------------------------------------------------
output "s3_bucket_name" {
  description = "Name of the S3 downloads bucket"
  value       = aws_s3_bucket.downloads.id
}

output "s3_bucket_arn" {
  description = "ARN of the S3 downloads bucket"
  value       = aws_s3_bucket.downloads.arn
}

output "s3_bucket_domain_name" {
  description = "Regional domain name of the S3 bucket"
  value       = aws_s3_bucket.downloads.bucket_regional_domain_name
}

#------------------------------------------------------------------------------
# CloudFront Outputs
#------------------------------------------------------------------------------
output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID"
  value       = aws_cloudfront_distribution.downloads.id
}

output "cloudfront_distribution_arn" {
  description = "CloudFront distribution ARN"
  value       = aws_cloudfront_distribution.downloads.arn
}

output "cloudfront_domain_name" {
  description = "CloudFront domain name - use for CNAME in DigitalOcean DNS"
  value       = aws_cloudfront_distribution.downloads.domain_name
}

#------------------------------------------------------------------------------
# DNS Setup Instructions (DigitalOcean)
#------------------------------------------------------------------------------
output "digitalocean_dns_instructions" {
  description = "Instructions for DigitalOcean DNS setup"
  value       = <<-EOT

    ============================================================
    DigitalOcean DNS Records Required
    ============================================================

    1. ACM VALIDATION (add FIRST, wait for cert to validate):
       See: acm_validation_records output above

    2. CNAME RECORD (add AFTER cert validates):
       Name:  download
       Type:  CNAME
       Value: ${aws_cloudfront_distribution.downloads.domain_name}

    ============================================================
    Upload files:
      aws s3 cp myfile.zip s3://${aws_s3_bucket.downloads.id}/myfile.zip

    Download URL:
      https://${var.domain_name}/myfile.zip

    Invalidate cache after updates:
      aws cloudfront create-invalidation \
        --distribution-id ${aws_cloudfront_distribution.downloads.id} \
        --paths "/*"
    ============================================================
  EOT
}
