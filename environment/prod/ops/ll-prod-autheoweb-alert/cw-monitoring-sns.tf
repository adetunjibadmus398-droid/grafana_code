# SNS Topic for CloudWatch Monitoring Alerts

# SNS Topic (optional - can use existing)
resource "aws_sns_topic" "monitoring_alerts" {
  count = var.create_sns_topic ? 1 : 0
  
  name         = "${var.project_name}-monitoring-alerts-${var.environment}"
  display_name = "CloudWatch Monitoring Alerts - ${var.project_name} ${upper(var.environment)}"

  tags = {
    Name        = "${var.project_name}-monitoring-alerts-${var.environment}"
    Environment = var.environment
    Purpose     = "CloudWatch monitoring alerts"
  }
}

# Email subscriptions (if creating new topic)
resource "aws_sns_topic_subscription" "email_alerts" {
  count = var.create_sns_topic ? length(var.sns_email_endpoints) : 0
  
  topic_arn = aws_sns_topic.monitoring_alerts[0].arn
  protocol  = "email"
  endpoint  = var.sns_email_endpoints[count.index]
}

# Local variable for SNS topic ARN (use existing or newly created)
locals {
  sns_topic_arn = var.create_sns_topic ? aws_sns_topic.monitoring_alerts[0].arn : var.sns_topic_arn
}
