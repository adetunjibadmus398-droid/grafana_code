output "acm_certificate_arn" {
  description = "ACM certificate ARN"
  value       = aws_acm_certificate.main.arn
}

output "acm_certificate_domain_validation_options" {
  description = "ACM certificate domain validation options (for DNS records)"
  value       = aws_acm_certificate.main.domain_validation_options
}
