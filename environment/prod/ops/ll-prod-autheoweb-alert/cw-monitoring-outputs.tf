# Outputs for CloudWatch Monitoring

# SNS Topic
output "sns_topic_arn" {
  description = "SNS topic ARN for monitoring alerts"
  value       = local.sns_topic_arn
}

output "sns_topic_name" {
  description = "SNS topic name (if created)"
  value       = var.create_sns_topic ? aws_sns_topic.monitoring_alerts[0].name : "Using existing topic"
}

# Monitored Instances
output "monitored_instance_ids" {
  description = "List of instance IDs being monitored"
  value       = data.aws_instances.monitored.ids
}

output "monitored_instance_count" {
  description = "Number of instances being monitored"
  value       = length(data.aws_instances.monitored.ids)
}

output "monitored_instance_names" {
  description = "Names of instances being monitored"
  value       = [for i in data.aws_instance.monitored : i.tags.Name]
}

# Alarms Created
output "cpu_alarms" {
  description = "CPU alarm names"
  value = {
    high     = [for alarm in aws_cloudwatch_metric_alarm.cpu_high : alarm.alarm_name]
    critical = [for alarm in aws_cloudwatch_metric_alarm.cpu_critical : alarm.alarm_name]
  }
}

output "memory_alarms" {
  description = "Memory alarm names (requires CloudWatch agent)"
  value = {
    high     = [for alarm in aws_cloudwatch_metric_alarm.memory_high : alarm.alarm_name]
    critical = [for alarm in aws_cloudwatch_metric_alarm.memory_critical : alarm.alarm_name]
  }
}

output "disk_alarms" {
  description = "Disk alarm names (requires CloudWatch agent)"
  value = {
    high     = [for alarm in aws_cloudwatch_metric_alarm.disk_high : alarm.alarm_name]
    critical = [for alarm in aws_cloudwatch_metric_alarm.disk_critical : alarm.alarm_name]
  }
}

# CloudWatch Agent
output "cloudwatch_agent_document" {
  description = "SSM document name for CloudWatch agent installation"
  value       = aws_ssm_document.install_cloudwatch_agent.name
}

output "cloudwatch_agent_association_id" {
  description = "SSM association ID for CloudWatch agent"
  value       = aws_ssm_association.cloudwatch_agent.id
}

# Configuration
output "monitoring_configuration" {
  description = "Summary of monitoring configuration"
  value = {
    project             = var.project_name
    environment         = var.environment
    instance_tag_filter = "${var.instance_tag_key}=${var.instance_tag_value}"
    thresholds = {
      cpu_high      = var.cpu_high_threshold
      cpu_critical  = var.cpu_critical_threshold
      memory_high   = var.memory_high_threshold
      memory_critical = var.memory_critical_threshold
      disk_high     = var.disk_high_threshold
      disk_critical = var.disk_critical_threshold
    }
    alarms_per_instance = 6
    total_alarms        = length(data.aws_instances.monitored.ids) * 6
  }
}
