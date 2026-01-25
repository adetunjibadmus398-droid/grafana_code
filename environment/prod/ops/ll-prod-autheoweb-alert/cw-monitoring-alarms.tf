# CloudWatch Alarms for EC2 Instances
# Finds instances by tag and creates alarms for each

# Data source to find instances by tag
data "aws_instances" "monitored" {
  filter {
    name   = "tag:${var.instance_tag_key}"
    values = [var.instance_tag_value]
  }

  filter {
    name   = "instance-state-name"
    values = ["running", "stopped"]
  }
}

# Get instance details for each instance
data "aws_instance" "monitored" {
  count       = length(data.aws_instances.monitored.ids)
  instance_id = data.aws_instances.monitored.ids[count.index]
}

# CPU High Alarm (80%)
resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  count = length(data.aws_instances.monitored.ids)

  alarm_name          = "${var.project_name}-${data.aws_instance.monitored[count.index].tags.Name}-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.evaluation_periods
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = var.period
  statistic           = "Average"
  threshold           = var.cpu_high_threshold
  alarm_description   = "CPU utilization above ${var.cpu_high_threshold}% for ${var.project_name}"
  treat_missing_data  = var.treat_missing_data

  dimensions = {
    InstanceId = data.aws_instances.monitored.ids[count.index]
  }

  alarm_actions = local.sns_topic_arn != "" ? [local.sns_topic_arn] : []
  ok_actions    = local.sns_topic_arn != "" ? [local.sns_topic_arn] : []

  tags = {
    Name        = "${var.project_name}-cpu-high-${data.aws_instance.monitored[count.index].tags.Name}"
    Environment = var.environment
    Severity    = "High"
    MetricType  = "CPU"
  }
}

# CPU Critical Alarm (95%)
resource "aws_cloudwatch_metric_alarm" "cpu_critical" {
  count = length(data.aws_instances.monitored.ids)

  alarm_name          = "${var.project_name}-${data.aws_instance.monitored[count.index].tags.Name}-cpu-critical"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.evaluation_periods
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = var.period
  statistic           = "Average"
  threshold           = var.cpu_critical_threshold
  alarm_description   = "CPU utilization above ${var.cpu_critical_threshold}% for ${var.project_name}"
  treat_missing_data  = var.treat_missing_data

  dimensions = {
    InstanceId = data.aws_instances.monitored.ids[count.index]
  }

  alarm_actions = local.sns_topic_arn != "" ? [local.sns_topic_arn] : []
  ok_actions    = local.sns_topic_arn != "" ? [local.sns_topic_arn] : []

  tags = {
    Name        = "${var.project_name}-cpu-critical-${data.aws_instance.monitored[count.index].tags.Name}"
    Environment = var.environment
    Severity    = "Critical"
    MetricType  = "CPU"
  }
}

# Memory High Alarm (80%)
# Requires CloudWatch agent
resource "aws_cloudwatch_metric_alarm" "memory_high" {
  count = length(data.aws_instances.monitored.ids)

  alarm_name          = "${var.project_name}-${data.aws_instance.monitored[count.index].tags.Name}-memory-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.evaluation_periods
  metric_name         = "mem_used_percent"
  namespace           = "CWAgent"
  period              = var.period
  statistic           = "Average"
  threshold           = var.memory_high_threshold
  alarm_description   = "Memory utilization above ${var.memory_high_threshold}% for ${var.project_name}"
  treat_missing_data  = var.treat_missing_data

  dimensions = {
    InstanceId = data.aws_instances.monitored.ids[count.index]
  }

  alarm_actions = local.sns_topic_arn != "" ? [local.sns_topic_arn] : []
  ok_actions    = local.sns_topic_arn != "" ? [local.sns_topic_arn] : []

  tags = {
    Name        = "${var.project_name}-memory-high-${data.aws_instance.monitored[count.index].tags.Name}"
    Environment = var.environment
    Severity    = "High"
    MetricType  = "Memory"
  }
}

# Memory Critical Alarm (95%)
resource "aws_cloudwatch_metric_alarm" "memory_critical" {
  count = length(data.aws_instances.monitored.ids)

  alarm_name          = "${var.project_name}-${data.aws_instance.monitored[count.index].tags.Name}-memory-critical"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.evaluation_periods
  metric_name         = "mem_used_percent"
  namespace           = "CWAgent"
  period              = var.period
  statistic           = "Average"
  threshold           = var.memory_critical_threshold
  alarm_description   = "Memory utilization above ${var.memory_critical_threshold}% for ${var.project_name}"
  treat_missing_data  = var.treat_missing_data

  dimensions = {
    InstanceId = data.aws_instances.monitored.ids[count.index]
  }

  alarm_actions = local.sns_topic_arn != "" ? [local.sns_topic_arn] : []
  ok_actions    = local.sns_topic_arn != "" ? [local.sns_topic_arn] : []

  tags = {
    Name        = "${var.project_name}-memory-critical-${data.aws_instance.monitored[count.index].tags.Name}"
    Environment = var.environment
    Severity    = "Critical"
    MetricType  = "Memory"
  }
}

# Disk High Alarm (80%)
# Requires CloudWatch agent
resource "aws_cloudwatch_metric_alarm" "disk_high" {
  count = length(data.aws_instances.monitored.ids)

  alarm_name          = "${var.project_name}-${data.aws_instance.monitored[count.index].tags.Name}-disk-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.evaluation_periods
  metric_name         = "disk_used_percent"
  namespace           = "CWAgent"
  period              = var.period
  statistic           = "Average"
  threshold           = var.disk_high_threshold
  alarm_description   = "Disk utilization above ${var.disk_high_threshold}% for ${var.project_name}"
  treat_missing_data  = var.treat_missing_data

  dimensions = {
    InstanceId = data.aws_instances.monitored.ids[count.index]
    path       = "/"
    device     = "xvda1"
    fstype     = "xfs"
  }

  alarm_actions = local.sns_topic_arn != "" ? [local.sns_topic_arn] : []
  ok_actions    = local.sns_topic_arn != "" ? [local.sns_topic_arn] : []

  tags = {
    Name        = "${var.project_name}-disk-high-${data.aws_instance.monitored[count.index].tags.Name}"
    Environment = var.environment
    Severity    = "High"
    MetricType  = "Disk"
  }
}

# Disk Critical Alarm (90%)
resource "aws_cloudwatch_metric_alarm" "disk_critical" {
  count = length(data.aws_instances.monitored.ids)

  alarm_name          = "${var.project_name}-${data.aws_instance.monitored[count.index].tags.Name}-disk-critical"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.evaluation_periods
  metric_name         = "disk_used_percent"
  namespace           = "CWAgent"
  period              = var.period
  statistic           = "Average"
  threshold           = var.disk_critical_threshold
  alarm_description   = "Disk utilization above ${var.disk_critical_threshold}% for ${var.project_name}"
  treat_missing_data  = var.treat_missing_data

  dimensions = {
    InstanceId = data.aws_instances.monitored.ids[count.index]
    path       = "/"
    device     = "xvda1"
    fstype     = "xfs"
  }

  alarm_actions = local.sns_topic_arn != "" ? [local.sns_topic_arn] : []
  ok_actions    = local.sns_topic_arn != "" ? [local.sns_topic_arn] : []

  tags = {
    Name        = "${var.project_name}-disk-critical-${data.aws_instance.monitored[count.index].tags.Name}"
    Environment = var.environment
    Severity    = "Critical"
    MetricType  = "Disk"
  }
}
