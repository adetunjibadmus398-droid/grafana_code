# Example terraform.tfvars for CloudWatch Monitoring
# Copy this file and customize for your environment

# Basic Configuration
environment  = "prod"
project_name = "autheo-web"
aws_region   = "us-east-1"

# SNS Configuration
# Option 1: Create new SNS topic
create_sns_topic    = true
sns_email_endpoints = ["wkhan@launchlegends.io", "support@autheo.com" ]

# Option 2: Use existing SNS topic
# create_sns_topic = false
# sns_topic_arn    = "arn:aws:sns:us-east-1:134857759015:ll-prod-autheo-web-alerts"

# Instance Targeting
# Monitors all instances matching this tag pattern
instance_tag_key   = "Name"
instance_tag_value = "ll-prod-autheo-web-*"

# CPU Thresholds (%)
cpu_high_threshold     = 70  # Warning
cpu_critical_threshold = 85  # Critical

# Memory Thresholds (%)
memory_high_threshold     = 70  # Warning
memory_critical_threshold = 85  # Critical

# Disk Thresholds (%)
disk_high_threshold     = 70  # Warning
disk_critical_threshold = 85  # Critical

# Alarm Configuration
evaluation_periods = 2      # Alarm after 2 consecutive periods
period             = 300    # 5 minutes per period
treat_missing_data = "notBreaching"  # Don't alarm on missing data
