#------------------------------------------------------------------------------
# Outputs - Pass through from module
#------------------------------------------------------------------------------

output "alb_dns_name" {
  description = "ALB DNS name for CNAME records"
  value       = module.valkra.alb_dns_name
}

output "acm_certificate_validation" {
  description = "ACM certificate DNS validation options"
  value       = module.valkra.acm_certificate_domain_validation_options
}

output "ecr_repository_urls" {
  description = "ECR repository URLs"
  value       = module.valkra.ecr_repository_urls
}

output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = module.valkra.ecs_cluster_name
}

output "frontend_url" {
  description = "Frontend URL"
  value       = module.valkra.frontend_url
}

output "backend_url" {
  description = "Backend URL"
  value       = module.valkra.backend_url
}

output "rds_endpoint" {
  description = "RDS endpoint"
  value       = module.valkra.rds_endpoint
}

output "redis_endpoint" {
  description = "Redis endpoint"
  value       = module.valkra.redis_endpoint
}

output "dns_instructions" {
  description = "DNS configuration instructions"
  value       = module.valkra.dns_instructions
}

output "deployment_commands" {
  description = "Deployment commands"
  value       = module.valkra.deployment_commands
}
