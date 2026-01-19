#------------------------------------------------------------------------------
# ACM Certificate (DNS Validation via DigitalOcean)
#------------------------------------------------------------------------------
resource "aws_acm_certificate" "main" {
  domain_name               = var.domain_name
  subject_alternative_names = ["*.${var.domain_name}"]
  validation_method         = "DNS"

  tags = merge(var.tags, {
    Name = "${var.domain_name}-cert"
  })

  lifecycle {
    create_before_destroy = true
  }
}
