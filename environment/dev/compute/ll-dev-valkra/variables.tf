#------------------------------------------------------------------------------
# General
#------------------------------------------------------------------------------
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "project" {
  description = "Project name"
  type        = string
  default     = "valkra"
}

variable "owner" {
  description = "Owner of the resources"
  type        = string
  default     = "devops"
}

#------------------------------------------------------------------------------
# Existing VPC Resources (from ll-dev)
#------------------------------------------------------------------------------
variable "vpc_id" {
  description = "Existing VPC ID"
  type        = string
  default     = "vpc-04c90232f7a7dacdb"
}

variable "public_subnet_ids" {
  description = "List of public subnet IDs for ALB"
  type        = list(string)
  default = [
    "subnet-04d22f1eac26d66c4", # dev-vpc-public-us-east-1a
    "subnet-0a4297e98bb1bbc4d"  # dev-vpc-public-us-east-1b
  ]
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for ECS, RDS, etc."
  type        = list(string)
  default = [
    "subnet-0af057f25b30097a5", # dev-vpc-private-us-east-1a
    "subnet-09bd3c3e0753dbfbb"  # dev-vpc-private-us-east-1b
  ]
}

variable "nat_gateway_id" {
  description = "Existing NAT Gateway ID"
  type        = string
  default     = "nat-05c486038311a2e75"
}

variable "nat_gateway_eip" {
  description = "NAT Gateway Elastic IP (for Atlas whitelist)"
  type        = string
  default     = "18.235.150.236"
}

#------------------------------------------------------------------------------
# Domain Configuration
#------------------------------------------------------------------------------
variable "domain_name" {
  description = "Base domain name"
  type        = string
  default     = "dev.valkra.autheo.com"
}

variable "frontend_subdomain" {
  description = "Frontend subdomain"
  type        = string
  default     = "app"
}

variable "backend_subdomain" {
  description = "Backend subdomain"
  type        = string
  default     = "api"
}

#------------------------------------------------------------------------------
# ECS EC2 Configuration
#------------------------------------------------------------------------------
variable "ecs_instance_type" {
  description = "EC2 instance type for ECS cluster"
  type        = string
  default     = "t3a.medium"
}

variable "ecs_instance_type_fallback" {
  description = "Fallback EC2 instance type for ECS cluster"
  type        = string
  default     = "t3.medium"
}

variable "ecs_root_volume_size" {
  description = "Root volume size in GB"
  type        = number
  default     = 100
}

#------------------------------------------------------------------------------
# Database Configuration
#------------------------------------------------------------------------------
variable "rds_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.micro"
}

variable "rds_allocated_storage" {
  description = "RDS allocated storage in GB"
  type        = number
  default     = 20
}

variable "rds_db_name" {
  description = "RDS database name"
  type        = string
  default     = "valkra"
}

variable "rds_username" {
  description = "RDS master username"
  type        = string
  default     = "valkra_admin"
}

variable "redis_node_type" {
  description = "ElastiCache Redis node type"
  type        = string
  default     = "cache.t3.micro"
}

#------------------------------------------------------------------------------
# Container Configuration
#------------------------------------------------------------------------------
variable "backend_cpu" {
  description = "Backend container CPU units"
  type        = number
  default     = 1024
}

variable "backend_memory" {
  description = "Backend container memory in MB"
  type        = number
  default     = 1792
}

variable "frontend_cpu" {
  description = "Frontend container CPU units"
  type        = number
  default     = 512
}

variable "frontend_memory" {
  description = "Frontend container memory in MB"
  type        = number
  default     = 896
}

variable "worker_cpu" {
  description = "Worker container CPU units"
  type        = number
  default     = 512
}

variable "worker_memory" {
  description = "Worker container memory in MB"
  type        = number
  default     = 896
}
