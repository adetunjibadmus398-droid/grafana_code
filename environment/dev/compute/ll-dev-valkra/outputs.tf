#------------------------------------------------------------------------------
# Root Outputs
#------------------------------------------------------------------------------

#------------------------------------------------------------------------------
# Load Balancer
#------------------------------------------------------------------------------
output "alb_dns_name" {
  description = "ALB DNS name (use for CNAME records in DigitalOcean)"
  value       = module.alb.dns_name
}

output "acm_certificate_validation_options" {
  description = "ACM certificate DNS validation options (add to DigitalOcean)"
  value       = module.acm.acm_certificate_domain_validation_options
}

#------------------------------------------------------------------------------
# ECR Repositories
#------------------------------------------------------------------------------
output "ecr_backend_url" {
  description = "Backend ECR repository URL"
  value       = module.ecr.backend_repository_url
}

output "ecr_frontend_url" {
  description = "Frontend ECR repository URL"
  value       = module.ecr.frontend_repository_url
}

output "ecr_worker_url" {
  description = "Worker ECR repository URL"
  value       = module.ecr.worker_repository_url
}

#------------------------------------------------------------------------------
# Database
#------------------------------------------------------------------------------
output "rds_endpoint" {
  description = "RDS PostgreSQL endpoint"
  value       = module.database.rds_endpoint
}

output "redis_endpoint" {
  description = "ElastiCache Redis endpoint"
  value       = module.database.redis_configuration_endpoint
}

#------------------------------------------------------------------------------
# ECS
#------------------------------------------------------------------------------
output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = module.compute.ecs_cluster_name
}

#------------------------------------------------------------------------------
# URLs
#------------------------------------------------------------------------------
output "frontend_url" {
  description = "Frontend URL"
  value       = "https://${local.frontend_fqdn}"
}

output "backend_url" {
  description = "Backend API URL"
  value       = "https://${local.backend_fqdn}"
}

#------------------------------------------------------------------------------
# Atlas Configuration
#------------------------------------------------------------------------------
output "nat_gateway_ip" {
  description = "NAT Gateway IP (whitelist in MongoDB Atlas)"
  value       = var.nat_gateway_eip
}

#------------------------------------------------------------------------------
# DNS Instructions
#------------------------------------------------------------------------------
output "dns_instructions" {
  description = "DNS records to create in DigitalOcean"
  value       = <<-EOT
    
    ============================================================
    DNS RECORDS TO CREATE IN DIGITALOCEAN
    ============================================================
    
    1. ACM Certificate Validation (create FIRST, wait for validation):
       Check the acm_certificate_validation_options output above
       
    2. Application CNAME Records:
       Type: CNAME
       Name: app.dev.valkra
       Value: ${module.alb.dns_name}
       
       Type: CNAME  
       Name: api.dev.valkra
       Value: ${module.alb.dns_name}
    
    ============================================================
    MONGODB ATLAS CONFIGURATION
    ============================================================
    
    Whitelist this IP in Network Access:
    ${var.nat_gateway_eip}
    
    Update the secret /valkra/dev/database/mongodb-uri with your Atlas connection string.
    
    ============================================================
  EOT
}
