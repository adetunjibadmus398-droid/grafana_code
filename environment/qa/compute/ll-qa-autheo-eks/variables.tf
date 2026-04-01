################################################################################
# QA Environment Variables
# Based on ll-dev-eks-01 configuration
# Defaults set for QA - override as needed
################################################################################

# ── General ──────────────────────────────────────────────────────────────────

variable "project_name" {
  description = "Project name prefix for all resources"
  type        = string
  default     = "ll"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "qa"
}

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "aws_account_id" {
  description = "AWS account ID (dev/qa share the same account)"
  type        = string
  default     = "134400980050"
}

variable "tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default = {
    Project     = "LaunchLegends"
    Environment = "qa"
    ManagedBy   = "terraform"
    Team        = "DevOps"
  }
}

# ── Networking ───────────────────────────────────────────────────────────────

variable "vpc_cidr" {
  description = "VPC CIDR block for QA (dev is 10.10.0.0/16)"
  type        = string
  default     = "10.11.0.0/16"
}

variable "availability_zones" {
  description = "Availability zones"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDRs"
  type        = list(string)
  default     = ["10.11.0.0/24", "10.11.1.0/24"]
}

variable "private_subnet_cidrs" {
  description = "Private subnet CIDRs (EKS nodes)"
  type        = list(string)
  default     = ["10.11.2.0/24", "10.11.3.0/24"]
}

variable "database_subnet_cidrs" {
  description = "Database subnet CIDRs"
  type        = list(string)
  default     = ["10.11.10.0/24", "10.11.11.0/24"]
}

# ── EKS ──────────────────────────────────────────────────────────────────────

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
  default     = "ll-qa-eks-01"
}

variable "cluster_version" {
  description = "Kubernetes version"
  type        = string
  default     = "1.31"  # TODO: Match your dev cluster version
}

variable "service_cidr" {
  description = "Kubernetes service CIDR - CRITICAL: must match launch template user data"
  type        = string
  default     = "172.20.0.0/16"
}

# ── Node Group ───────────────────────────────────────────────────────────────

variable "node_instance_types" {
  description = "EC2 instance types for spot node group"
  type        = list(string)
  default     = ["t3.medium", "t3a.medium", "t3.large", "t3a.large"]
}

variable "node_desired_size" {
  description = "Desired number of nodes"
  type        = number
  default     = 2
}

variable "node_min_size" {
  description = "Minimum number of nodes"
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Maximum number of nodes"
  type        = number
  default     = 4
}

variable "node_disk_size" {
  description = "Node root volume size in GB"
  type        = number
  default     = 50
}

variable "node_capacity_type" {
  description = "Capacity type: ON_DEMAND or SPOT"
  type        = string
  default     = "SPOT"
}

# ── ALB ──────────────────────────────────────────────────────────────────────

variable "enable_alb" {
  description = "Whether to create an ALB"
  type        = bool
  default     = true
}

variable "alb_internal" {
  description = "Whether the ALB is internal"
  type        = bool
  default     = false
}

variable "certificate_arn" {
  description = "ACM certificate ARN for HTTPS listener"
  type        = string
  default     = ""  # TODO: Fill in your ACM certificate ARN
}

variable "alb_health_check_path" {
  description = "Health check path for target group"
  type        = string
  default     = "/health"
}

# ── IAM Users ────────────────────────────────────────────────────────────────

variable "iam_usernames" {
  description = "IAM usernames to grant EKS access"
  type        = list(string)
  default = [
    # TODO: Add your IAM usernames
  ]
}
