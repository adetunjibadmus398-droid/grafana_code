#------------------------------------------------------------------------------
# General
#------------------------------------------------------------------------------
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "autheo"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "prod"
}

variable "owner" {
  description = "Resource owner"
  type        = string
  default     = "devops-team"
}

variable "cost_center" {
  description = "Cost center for billing"
  type        = string
  default     = "engineering"
}

#------------------------------------------------------------------------------
# Domain / DNS
#------------------------------------------------------------------------------
variable "domain_name" {
  description = "Domain for the download site (e.g., download.autheo.com)"
  type        = string
  default     = "download.autheo.com"
}

#------------------------------------------------------------------------------
# S3
#------------------------------------------------------------------------------
variable "bucket_name" {
  description = "S3 bucket name for downloads"
  type        = string
  default     = "ll-prod-autheo-dl"
}

variable "enable_versioning" {
  description = "Enable S3 bucket versioning"
  type        = bool
  default     = true
}
