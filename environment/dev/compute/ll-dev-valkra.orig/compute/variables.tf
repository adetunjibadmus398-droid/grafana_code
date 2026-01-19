variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs"
  type        = list(string)
}

#------------------------------------------------------------------------------
# EC2 Configuration
#------------------------------------------------------------------------------
variable "ecs_ami_id" {
  description = "ECS-optimized AMI ID"
  type        = string
}

variable "ecs_instance_type" {
  description = "Primary EC2 instance type"
  type        = string
}

variable "ecs_instance_type_fallback" {
  description = "Fallback EC2 instance type"
  type        = string
}

variable "ecs_root_volume_size" {
  description = "Root EBS volume size in GB"
  type        = number
}

variable "ecs_security_group_id" {
  description = "Security group ID for ECS instances"
  type        = string
}

variable "ecs_instance_profile_name" {
  description = "IAM instance profile name for ECS instances"
  type        = string
}

#------------------------------------------------------------------------------
# Container Configuration
#------------------------------------------------------------------------------
variable "backend_cpu" {
  description = "Backend container CPU units"
  type        = number
}

variable "backend_memory" {
  description = "Backend container memory in MB"
  type        = number
}

variable "frontend_cpu" {
  description = "Frontend container CPU units"
  type        = number
}

variable "frontend_memory" {
  description = "Frontend container memory in MB"
  type        = number
}

variable "worker_cpu" {
  description = "Worker container CPU units"
  type        = number
}

variable "worker_memory" {
  description = "Worker container memory in MB"
  type        = number
}

#------------------------------------------------------------------------------
# ECR Repositories
#------------------------------------------------------------------------------
variable "backend_repository_url" {
  description = "Backend ECR repository URL"
  type        = string
}

variable "frontend_repository_url" {
  description = "Frontend ECR repository URL"
  type        = string
}

variable "worker_repository_url" {
  description = "Worker ECR repository URL"
  type        = string
}

#------------------------------------------------------------------------------
# Target Groups
#------------------------------------------------------------------------------
variable "backend_target_group_arn" {
  description = "Backend ALB target group ARN"
  type        = string
}

variable "frontend_target_group_arn" {
  description = "Frontend ALB target group ARN"
  type        = string
}

#------------------------------------------------------------------------------
# IAM Roles
#------------------------------------------------------------------------------
variable "ecs_task_execution_role_arn" {
  description = "ECS task execution role ARN"
  type        = string
}

variable "ecs_task_role_arn" {
  description = "ECS task role ARN"
  type        = string
}

#------------------------------------------------------------------------------
# EFS
#------------------------------------------------------------------------------
variable "efs_file_system_id" {
  description = "EFS file system ID for worker keys"
  type        = string
}

#------------------------------------------------------------------------------
# Secrets
#------------------------------------------------------------------------------
variable "secrets_arns" {
  description = "Map of secret ARNs"
  type        = map(string)
}

#------------------------------------------------------------------------------
# Log Groups
#------------------------------------------------------------------------------
variable "backend_log_group_name" {
  description = "Backend CloudWatch log group name"
  type        = string
}

variable "frontend_log_group_name" {
  description = "Frontend CloudWatch log group name"
  type        = string
}

variable "worker_log_group_name" {
  description = "Worker CloudWatch log group name"
  type        = string
}

#------------------------------------------------------------------------------
# URLs
#------------------------------------------------------------------------------
variable "frontend_url" {
  description = "Frontend URL"
  type        = string
}

variable "backend_url" {
  description = "Backend URL"
  type        = string
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}
