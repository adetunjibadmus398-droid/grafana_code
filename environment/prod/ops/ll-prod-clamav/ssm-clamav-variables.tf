# Variables for SSM ClamAV Installation
# Make this reusable across dev, qa, prod environments

variable "environment" {
  description = "Environment to target (prod, dev, qa)"
  type        = string
  default     = "prod"

  validation {
    condition     = contains(["prod", "dev", "qa"], var.environment)
    error_message = "Environment must be prod, dev, or qa"
  }
}

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

# SNS Topic Configuration
#variable "create_sns_topic" {
#  description = "Create new SNS topic (true) or use existing ARN (false)"
#  type        = bool
#  default     = true
#}

variable "sns_topic_arn" {
  description = "Existing SNS topic ARN (only used if create_sns_topic = false)"
  type        = string
  default     = ""
}

#variable "sns_email_endpoints" {
#  description = "List of email addresses to receive alerts"
#  type        = list(string)
#  default     = []
  
  # Example: ["admin@company.com", "security@company.com"]
#}

# S3 Bucket Configuration
variable "s3_bucket_prefix" {
  description = "Prefix for S3 bucket name (full name will be: prefix-environment-account_id)"
  type        = string
  default     = "ssm-clamav-logs"
}
