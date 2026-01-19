#------------------------------------------------------------------------------
# Monitoring Module - CloudWatch Log Groups
#------------------------------------------------------------------------------

resource "aws_cloudwatch_log_group" "backend" {
  name              = "/ecs/${var.name_prefix}/backend"
  retention_in_days = 14

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-backend-logs"
  })
}

resource "aws_cloudwatch_log_group" "frontend" {
  name              = "/ecs/${var.name_prefix}/frontend"
  retention_in_days = 14

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-frontend-logs"
  })
}

resource "aws_cloudwatch_log_group" "worker" {
  name              = "/ecs/${var.name_prefix}/worker"
  retention_in_days = 14

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-worker-logs"
  })
}

resource "aws_cloudwatch_log_group" "ecs_agent" {
  name              = "/ecs/${var.name_prefix}/ecs-agent"
  retention_in_days = 7

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-ecs-agent-logs"
  })
}
