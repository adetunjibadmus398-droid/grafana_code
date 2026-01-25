# SNS Topic for ClamAV Alerts
# Creates SNS topic for virus detection alerts

variable "create_sns_topic" {
  description = "Create new SNS topic or use existing"
  type        = bool
  default     = true
}

variable "sns_email_endpoints" {
  description = "List of email addresses for SNS alerts"
  type        = list(string)
  default     = []
}

# Create SNS topic if create_sns_topic = true
resource "aws_sns_topic" "clamav_alerts" {
  count = var.create_sns_topic ? 1 : 0

  name         = "clamav-alerts-${var.environment}"
  display_name = "ClamAV Virus Detection Alerts - ${upper(var.environment)}"

  tags = {
    Name        = "clamav-alerts-${var.environment}"
    Environment = var.environment
    Purpose     = "Antivirus alerts"
  }
}

# Email subscriptions
resource "aws_sns_topic_subscription" "email_alerts" {
  count = var.create_sns_topic && length(var.sns_email_endpoints) > 0 ? length(var.sns_email_endpoints) : 0

  topic_arn = aws_sns_topic.clamav_alerts[0].arn
  protocol  = "email"
  endpoint  = var.sns_email_endpoints[count.index]
}

# Use created topic or provided ARN
locals {
  sns_topic_arn = var.create_sns_topic ? aws_sns_topic.clamav_alerts[0].arn : var.sns_topic_arn
}
