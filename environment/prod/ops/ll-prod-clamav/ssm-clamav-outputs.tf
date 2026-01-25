# Outputs

# SNS Topic
output "sns_topic_arn" {
  description = "SNS topic ARN for ClamAV alerts"
  value       = local.sns_topic_arn
}

output "sns_topic_name" {
  description = "SNS topic name (if created)"
  value       = var.create_sns_topic ? aws_sns_topic.clamav_alerts[0].name : "Using existing topic"
}

# S3 Bucket
output "s3_logs_bucket" {
  description = "S3 bucket for SSM logs"
  value       = aws_s3_bucket.ssm_logs.id
}

output "s3_logs_bucket_arn" {
  description = "S3 bucket ARN"
  value       = aws_s3_bucket.ssm_logs.arn
}

# Resource Groups
output "resource_group_amazon_linux" {
  description = "Resource group name for Amazon Linux instances"
  value       = aws_resourcegroups_group.amazon_linux.name
}

output "resource_group_oracle_linux" {
  description = "Resource group name for Oracle Linux instances"
  value       = aws_resourcegroups_group.oracle_linux.name
}

output "resource_group_windows" {
  description = "Resource group name for Windows instances"
  value       = aws_resourcegroups_group.windows.name
}

# SSM Documents
output "ssm_document_amazon_linux" {
  description = "SSM document name for Amazon Linux"
  value       = aws_ssm_document.clamav_amazon_linux.name
}

output "ssm_document_oracle_linux" {
  description = "SSM document name for Oracle Linux"
  value       = aws_ssm_document.clamav_oracle_linux.name
}

output "ssm_document_windows" {
  description = "SSM document name for Windows"
  value       = aws_ssm_document.defender_windows.name
}

# SSM Associations
output "association_amazon_linux_id" {
  description = "Association ID for Amazon Linux"
  value       = aws_ssm_association.clamav_amazon_linux.id
}

output "association_oracle_linux_id" {
  description = "Association ID for Oracle Linux"
  value       = aws_ssm_association.clamav_oracle_linux.id
}

output "association_windows_id" {
  description = "Association ID for Windows"
  value       = aws_ssm_association.defender_windows.id
}

# Environment
output "environment" {
  description = "Target environment"
  value       = var.environment
}

# Resource Names Summary
output "resource_names" {
  description = "Summary of all created resource names"
  value = {
    sns_topic              = var.create_sns_topic ? aws_sns_topic.clamav_alerts[0].name : "external"
    s3_bucket              = aws_s3_bucket.ssm_logs.id
    resource_group_amzn    = aws_resourcegroups_group.amazon_linux.name
    resource_group_oracle  = aws_resourcegroups_group.oracle_linux.name
    resource_group_windows = aws_resourcegroups_group.windows.name
    environment            = var.environment
  }
}
