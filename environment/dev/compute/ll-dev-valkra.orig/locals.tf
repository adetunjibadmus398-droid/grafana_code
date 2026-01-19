#------------------------------------------------------------------------------
# Common Tags and Naming
#------------------------------------------------------------------------------
locals {
  name_prefix = "ll-${var.environment}-${var.project}"

  common_tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
    Owner       = var.owner
    Application = var.project
  }

  # Full domain names
  frontend_fqdn = "${var.frontend_subdomain}.${var.domain_name}"
  backend_fqdn  = "${var.backend_subdomain}.${var.domain_name}"

  # VPC CIDR (for reference)
  vpc_cidr = "10.10.0.0/16"
}
