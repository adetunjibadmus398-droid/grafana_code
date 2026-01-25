# SSM State Manager Associations
# Automatically runs when new instances are created with Environment tag

# Association for Amazon Linux instances
# Targets resource group instead of individual tags
resource "aws_ssm_association" "clamav_amazon_linux" {
  name = aws_ssm_document.clamav_amazon_linux.name

  # No schedule - run immediately on new instances
  apply_only_at_cron_interval = false

  # Target the resource group
  targets {
    key    = "resource-groups:Name"
    values = [aws_resourcegroups_group.amazon_linux.name]
  }

  parameters = {
    SNSTopic = local.sns_topic_arn
  }

  output_location {
    s3_bucket_name = aws_s3_bucket.ssm_logs.id
    s3_key_prefix  = "clamav-amazonlinux"
  }

  tags = {
    Name        = "ClamAV-AmazonLinux-${var.environment}"
    Environment = var.environment
  }
}

# Association for Oracle Linux 8/9 instances
# Targets resource group instead of individual tags
resource "aws_ssm_association" "clamav_oracle_linux" {
  name = aws_ssm_document.clamav_oracle_linux.name

  apply_only_at_cron_interval = false

  # Target the resource group
  targets {
    key    = "resource-groups:Name"
    values = [aws_resourcegroups_group.oracle_linux.name]
  }

  parameters = {
    SNSTopic = local.sns_topic_arn
  }

  output_location {
    s3_bucket_name = aws_s3_bucket.ssm_logs.id
    s3_key_prefix  = "clamav-oracle"
  }

  tags = {
    Name        = "ClamAV-OracleLinux-${var.environment}"
    Environment = var.environment
  }
}

# Association for Windows Server instances
# Targets resource group instead of individual tags
resource "aws_ssm_association" "defender_windows" {
  name = aws_ssm_document.defender_windows.name

  apply_only_at_cron_interval = false

  # Target the resource group
  targets {
    key    = "resource-groups:Name"
    values = [aws_resourcegroups_group.windows.name]
  }

  output_location {
    s3_bucket_name = aws_s3_bucket.ssm_logs.id
    s3_key_prefix  = "defender-windows"
  }

  tags = {
    Name        = "Defender-Windows-${var.environment}"
    Environment = var.environment
  }
}

# S3 bucket for SSM logs
# Bucket name format: {prefix}-{environment}-{account_id}
# Example: ssm-clamav-logs-prod-134857759015
resource "aws_s3_bucket" "ssm_logs" {
  bucket = "${var.s3_bucket_prefix}-${var.environment}-${data.aws_caller_identity.current.account_id}"

  tags = {
    Name        = "${var.s3_bucket_prefix}-${var.environment}"
    Environment = var.environment
    Purpose     = "SSM ClamAV command output logs"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "ssm_logs" {
  bucket = aws_s3_bucket.ssm_logs.id

  rule {
    id     = "delete-old-logs"
    status = "Enabled"

    expiration {
      days = 30
    }
  }
}

resource "aws_s3_bucket_public_access_block" "ssm_logs" {
  bucket = aws_s3_bucket.ssm_logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

data "aws_caller_identity" "current" {}
