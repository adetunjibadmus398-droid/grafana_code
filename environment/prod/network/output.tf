# VPC Outputs

output "vpc_id" {
  description = "The ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_arn" {
  description = "The ARN of the VPC"
  value       = module.vpc.vpc_arn
}

output "vpc_cidr_block" {
  description = "The CIDR block of the VPC"
  value       = module.vpc.vpc_cidr_block
}

# Subnet Outputs
output "public_subnets" {
  description = "List of IDs of public subnets"
  value       = module.vpc.public_subnets
}

output "private_subnets" {
  description = "List of IDs of private subnets"
  value       = module.vpc.private_subnets
}

output "database_subnets" {
  description = "List of IDs of database subnets"
  value       = try(module.vpc.database_subnets, [])
}

output "public_subnet_cidrs" {
  description = "List of CIDR blocks of public subnets"
  value       = var.public_subnets
}

output "private_subnet_cidrs" {
  description = "List of CIDR blocks of private subnets"
  value       = var.private_subnets
}

output "database_subnet_cidrs" {
  description = "List of CIDR blocks of database subnets"
  value       = var.database_subnets
}

# NAT Gateway Outputs
output "nat_gateway_ids" {
  description = "List of NAT Gateway IDs"
  value       = try(module.vpc.natgw_ids, [])
}

output "nat_public_ips" {
  description = "List of public Elastic IPs created for NAT Gateway"
  value       = try(module.vpc.nat_public_ips, [])
}

# VPC Endpoint Outputs - Use lookup to check if endpoint exists
output "vpc_endpoint_s3_id" {
  description = "The ID of VPC endpoint for S3"
  value       = try(lookup(module.vpc_endpoint.endpoints, "s3", null) != null ? module.vpc_endpoint.endpoints["s3"].id : null, null)
}

output "vpc_endpoint_sts_id" {
  description = "The ID of VPC endpoint for STS"
  value       = try(lookup(module.vpc_endpoint.endpoints, "sts", null) != null ? module.vpc_endpoint.endpoints["sts"].id : null, null)
}

output "vpc_endpoint_ec2_id" {
  description = "The ID of VPC endpoint for EC2"
  value       = try(lookup(module.vpc_endpoint.endpoints, "ec2", null) != null ? module.vpc_endpoint.endpoints["ec2"].id : null, null)
}

output "vpc_endpoint_ecr_api_id" {
  description = "The ID of VPC endpoint for ECR API"
  value       = try(lookup(module.vpc_endpoint.endpoints, "ecr-api", null) != null ? module.vpc_endpoint.endpoints["ecr-api"].id : null, null)
}

output "vpc_endpoint_ecr_dkr_id" {
  description = "The ID of VPC endpoint for ECR DKR"
  value       = try(lookup(module.vpc_endpoint.endpoints, "ecr-dkr", null) != null ? module.vpc_endpoint.endpoints["ecr-dkr"].id : null, null)
}

output "vpc_endpoint_logs_id" {
  description = "The ID of VPC endpoint for CloudWatch Logs"
  value       = try(lookup(module.vpc_endpoint.endpoints, "logs", null) != null ? module.vpc_endpoint.endpoints["logs"].id : null, null)
}

# Security Group Outputs
output "endpoint_security_group_id" {
  description = "Security group ID for VPC endpoints"
  value       = module.interface_endpoint_security_group.security_group_id
}

# EKS-Specific Outputs
output "eks_cluster_name_suggestion" {
  description = "Suggested EKS cluster name based on VPC tags"
  value       = "autheo-prod-eks-01"
}

output "eks_service_cidr_recommendation" {
  description = "Recommended Kubernetes service CIDR for EKS"
  value       = "172.20.0.0/16"
}

output "eks_dns_service_ip" {
  description = "Kubernetes DNS service IP (10th IP in service CIDR)"
  value       = "172.20.0.10"
}

output "vpc_dns_resolver_ip" {
  description = "VPC DNS resolver IP (2nd IP in VPC CIDR)"
  value       = "10.16.0.2"
}

# Database Outputs
output "database_subnet_group" {
  description = "ID of database subnet group"
  value       = try(module.vpc.database_subnet_group, null)
}

output "database_subnet_group_name" {
  description = "Name of database subnet group"
  value       = try(module.vpc.database_subnet_group_name, null)
}

# Summary Output
output "vpc_summary" {
  description = "Summary of VPC configuration"
  value = {
    vpc_id              = module.vpc.vpc_id
    vpc_cidr            = module.vpc.vpc_cidr_block
    availability_zones  = var.azs
    public_subnets      = length(module.vpc.public_subnets)
    private_subnets     = length(module.vpc.private_subnets)
    database_subnets    = try(length(module.vpc.database_subnets), 0)
    nat_gateways        = var.single_nat_gateway ? 1 : length(var.azs)
    vpc_endpoints       = try(length(keys(module.vpc_endpoint.endpoints)), 0)
  }
}
