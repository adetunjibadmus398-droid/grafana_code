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

output "public_subnets" {
  description = "The CIDR block of the VPC"
  value       = module.vpc.public_subnets
}


output "private_subnets" {
  description = "The CIDR block of the VPC"
  value       = module.vpc.public_subnets
}