# Variables for CloudWatch Monitoring Solution

variable "environment" {
  description = "Environment name (prod, dev, qa)"
  type        = string
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "autheo-web"
}

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

# SNS Configuration
variable "create_sns_topic" {
  description = "Create new SNS topic or use existing"
  type        = bool
  default     = true
}

variable "sns_topic_arn" {
  description = "Existing SNS topic ARN (if create_sns_topic = false)"
  type        = string
  default     = ""
}

variable "sns_email_endpoints" {
  description = "Email addresses for alert notifications"
  type        = list(string)
  default     = []
}

# CPU Alarm Thresholds
variable "cpu_high_threshold" {
  description = "CPU utilization threshold for high alarm (%)"
  type        = number
  default     = 80
}

variable "cpu_critical_threshold" {
  description = "CPU utilization threshold for critical alarm (%)"
  type        = number
  default     = 95
}

# Memory Alarm Thresholds
variable "memory_high_threshold" {
  description = "Memory utilization threshold for high alarm (%)"
  type        = number
  default     = 80
}

variable "memory_critical_threshold" {
  description = "Memory utilization threshold for critical alarm (%)"
  type        = number
  default     = 95
}

# Disk Alarm Thresholds
variable "disk_high_threshold" {
  description = "Disk utilization threshold for high alarm (%)"
  type        = number
  default     = 80
}

variable "disk_critical_threshold" {
  description = "Disk utilization threshold for critical alarm (%)"
  type        = number
  default     = 90
}

# Alarm Configuration
variable "evaluation_periods" {
  description = "Number of periods to evaluate for alarm state"
  type        = number
  default     = 2
}

variable "period" {
  description = "Period in seconds for metric evaluation"
  type        = number
  default     = 300 # 5 minutes
}

variable "treat_missing_data" {
  description = "How to treat missing data (notBreaching, breaching, ignore, missing)"
  type        = string
  default     = "notBreaching"
}

# Instance Targeting
variable "instance_tag_key" {
  description = "Tag key to identify instances to monitor"
  type        = string
  default     = "Name"
}

variable "instance_tag_value" {
  description = "Tag value pattern to match instances (supports wildcards)"
  type        = string
  default     = "ll-prod-autheo-web-*"
}
