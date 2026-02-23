# Data sources
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# S3 bucket for Lambda code (optional)
resource "aws_s3_bucket" "lambda_code" {
  count  = var.upload_to_s3 && var.s3_bucket_name == "" ? 1 : 0
  bucket = "${var.lambda_function_name}-code-${random_string.bucket_suffix[0].result}"
}

resource "random_string" "bucket_suffix" {
  count   = var.upload_to_s3 && var.s3_bucket_name == "" ? 1 : 0
  length  = 8
  special = false
  upper   = false
}

resource "aws_s3_bucket_versioning" "lambda_code" {
  count  = var.upload_to_s3 && var.s3_bucket_name == "" ? 1 : 0
  bucket = aws_s3_bucket.lambda_code[0].id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "lambda_code" {
  count  = var.upload_to_s3 && var.s3_bucket_name == "" ? 1 : 0
  bucket = aws_s3_bucket.lambda_code[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Create Lambda deployment package
data "archive_file" "lambda_zip" {
  type        = "zip"
  output_path = "${path.module}/lambda_function.zip"
  source_file = "${path.module}/lambda_function.py"
}

# Upload to S3 if required
resource "aws_s3_object" "lambda_code" {
  count  = var.upload_to_s3 ? 1 : 0
  bucket = var.s3_bucket_name != "" ? var.s3_bucket_name : aws_s3_bucket.lambda_code[0].id
  key    = "lambda_function.zip"
  source = data.archive_file.lambda_zip.output_path
  etag   = data.archive_file.lambda_zip.output_md5
}

# IAM role for Lambda
resource "aws_iam_role" "lambda_role" {
  name = "${var.lambda_function_name}-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

# IAM policy for Lambda
resource "aws_iam_role_policy" "lambda_policy" {
  name = "${var.lambda_function_name}-policy"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:log-group:/aws/lambda/${var.lambda_function_name}:*"
      },
      {
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:StartInstances",
          "ec2:StopInstances"
        ]
        Resource = "*"
      }
    ]
  })
}

# CloudWatch Log Group
resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = "/aws/lambda/${var.lambda_function_name}"
  retention_in_days = 30
}

# Lambda function
resource "aws_lambda_function" "ec2_scheduler" {
  function_name = var.lambda_function_name
  role          = aws_iam_role.lambda_role.arn
  handler       = "lambda_function.lambda_handler"
  runtime       = "python3.11"
  timeout       = 60

  # Use S3 or local zip file
  s3_bucket         = var.upload_to_s3 ? (var.s3_bucket_name != "" ? var.s3_bucket_name : aws_s3_bucket.lambda_code[0].id) : null
  s3_key            = var.upload_to_s3 ? aws_s3_object.lambda_code[0].key : null
  s3_object_version = var.upload_to_s3 ? aws_s3_object.lambda_code[0].version_id : null

  filename         = var.upload_to_s3 ? null : data.archive_file.lambda_zip.output_path
  source_code_hash = var.upload_to_s3 ? null : data.archive_file.lambda_zip.output_base64sha256

  environment {
    variables = {
      WEEKEND_INSTANCE_IDS           = jsonencode(var.weekend_instance_ids)
      WEEKDAY_AFTERNOON_INSTANCE_IDS = jsonencode(var.weekday_afternoon_instance_ids)
      WEEKEND_ASG_NAMES              = jsonencode(var.weekend_asg_names)
      WEEKDAY_AFTERNOON_ASG_NAMES    = jsonencode(var.weekday_afternoon_asg_names)
    }
  }

  depends_on = [
    aws_iam_role_policy.lambda_policy,
    aws_cloudwatch_log_group.lambda_logs,
  ]
}

# EventBridge Scheduler Role
resource "aws_iam_role" "scheduler_role" {
  name = "${var.lambda_function_name}-event-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "scheduler.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "scheduler_policy" {
  name = "${var.lambda_function_name}-event-policy"
  role = aws_iam_role.scheduler_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "lambda:InvokeFunction"
        ]
        Resource = aws_lambda_function.ec2_scheduler.arn
      }
    ]
  })
}

# EventBridge Schedule Group
resource "aws_scheduler_schedule_group" "ec2_scheduler_group" {
  name = "${var.lambda_function_name}-group"
}

# Friday 5pm EST - Stop weekend instances
resource "aws_scheduler_schedule" "stop_weekend_instances" {
  name       = "${var.lambda_function_name}-stop-weekend"
  group_name = aws_scheduler_schedule_group.ec2_scheduler_group.name

  flexible_time_window {
    mode = "OFF"
  }

  # Friday 5pm EST
  schedule_expression          = "cron(0 22 ? * FRI *)"
  schedule_expression_timezone = "America/New_York"

  target {
    arn      = aws_lambda_function.ec2_scheduler.arn
    role_arn = aws_iam_role.scheduler_role.arn

    input = jsonencode({
      action        = "stop"
      schedule_type = "weekend"
    })
  }
}

# Sunday 5pm EST - Start weekend instances
resource "aws_scheduler_schedule" "start_weekend_instances" {
  name       = "${var.lambda_function_name}-start-weekend"
  group_name = aws_scheduler_schedule_group.ec2_scheduler_group.name

  flexible_time_window {
    mode = "OFF"
  }

  # Sunday 8pm EST
  schedule_expression          = "cron(0 1 ? * MON *)"
  schedule_expression_timezone = "America/New_York"

  target {
    arn      = aws_lambda_function.ec2_scheduler.arn
    role_arn = aws_iam_role.scheduler_role.arn

    input = jsonencode({
      action        = "start"
      schedule_type = "weekend"
    })
  }
}

# Monday-Thursday 2pm EST - Stop weekday afternoon instances
resource "aws_scheduler_schedule" "stop_weekday_afternoon_instances" {
  name       = "${var.lambda_function_name}-stop-weekday-afternoon"
  group_name = aws_scheduler_schedule_group.ec2_scheduler_group.name

  flexible_time_window {
    mode = "OFF"
  }

  # Monday-Thursday 2pm EST
  schedule_expression          = "cron(0 19 ? * MON-THU *)"
  schedule_expression_timezone = "America/New_York"

  target {
    arn      = aws_lambda_function.ec2_scheduler.arn
    role_arn = aws_iam_role.scheduler_role.arn

    input = jsonencode({
      action        = "stop"
      schedule_type = "weekday_afternoon"
    })
  }
}

# Monday-Thursday 8pm EST - Start weekday afternoon instances
resource "aws_scheduler_schedule" "start_weekday_afternoon_instances" {
  name       = "${var.lambda_function_name}-start-weekday-afternoon"
  group_name = aws_scheduler_schedule_group.ec2_scheduler_group.name

  flexible_time_window {
    mode = "OFF"
  }

  # Monday-Thursday 8pm EST
  schedule_expression          = "cron(0 1 ? * TUE-FRI *)"
  schedule_expression_timezone = "America/New_York"

  target {
    arn      = aws_lambda_function.ec2_scheduler.arn
    role_arn = aws_iam_role.scheduler_role.arn

    input = jsonencode({
      action        = "start"
      schedule_type = "weekday_afternoon"
    })
  }
}

# Lambda permissions for EventBridge
resource "aws_lambda_permission" "allow_eventbridge_stop_weekend" {
  statement_id  = "AllowExecutionFromEventBridgeStopWeekend"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ec2_scheduler.function_name
  principal     = "scheduler.amazonaws.com"
  source_arn    = aws_scheduler_schedule.stop_weekend_instances.arn
}

resource "aws_lambda_permission" "allow_eventbridge_start_weekend" {
  statement_id  = "AllowExecutionFromEventBridgeStartWeekend"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ec2_scheduler.function_name
  principal     = "scheduler.amazonaws.com"
  source_arn    = aws_scheduler_schedule.start_weekend_instances.arn
}

resource "aws_lambda_permission" "allow_eventbridge_stop_weekday_afternoon" {
  statement_id  = "AllowExecutionFromEventBridgeStopWeekdayAfternoon"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ec2_scheduler.function_name
  principal     = "scheduler.amazonaws.com"
  source_arn    = aws_scheduler_schedule.stop_weekday_afternoon_instances.arn
}

resource "aws_lambda_permission" "allow_eventbridge_start_weekday_afternoon" {
  statement_id  = "AllowExecutionFromEventBridgeStartWeekdayAfternoon"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ec2_scheduler.function_name
  principal     = "scheduler.amazonaws.com"
  source_arn    = aws_scheduler_schedule.start_weekday_afternoon_instances.arn
}

# Outputs
output "lambda_function_name" {
  description = "Name of the Lambda function"
  value       = aws_lambda_function.ec2_scheduler.function_name
}

output "lambda_function_arn" {
  description = "ARN of the Lambda function"
  value       = aws_lambda_function.ec2_scheduler.arn
}

output "weekend_stop_schedule_arn" {
  description = "ARN of the weekend stop instances schedule"
  value       = aws_scheduler_schedule.stop_weekend_instances.arn
}

output "weekend_start_schedule_arn" {
  description = "ARN of the weekend start instances schedule"
  value       = aws_scheduler_schedule.start_weekend_instances.arn
}

output "weekday_afternoon_stop_schedule_arn" {
  description = "ARN of the weekday afternoon stop instances schedule"
  value       = aws_scheduler_schedule.stop_weekday_afternoon_instances.arn
}

output "weekday_afternoon_start_schedule_arn" {
  description = "ARN of the weekday afternoon start instances schedule"
  value       = aws_scheduler_schedule.start_weekday_afternoon_instances.arn
}

output "s3_bucket_name" {
  description = "S3 bucket name (if created)"
  value       = var.upload_to_s3 && var.s3_bucket_name == "" ? aws_s3_bucket.lambda_code[0].id : var.s3_bucket_name
}