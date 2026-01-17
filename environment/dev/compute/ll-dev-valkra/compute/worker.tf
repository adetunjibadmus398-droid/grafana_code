#------------------------------------------------------------------------------
# Worker Service - Rust Background Worker (with EFS for keys)
#------------------------------------------------------------------------------

resource "aws_ecs_task_definition" "worker" {
  family                   = "${var.name_prefix}-worker"
  network_mode             = "bridge"
  requires_compatibilities = ["EC2"]
  execution_role_arn       = var.ecs_task_execution_role_arn
  task_role_arn            = var.ecs_task_role_arn

  # EFS volume for worker keys
  volume {
    name = "worker-keys"

    efs_volume_configuration {
      file_system_id     = var.efs_file_system_id
      root_directory     = "/worker_keys"
      transit_encryption = "ENABLED"
    }
  }

  container_definitions = jsonencode([
    {
      name      = "worker"
      image     = "${var.worker_repository_url}:latest"
      cpu       = var.worker_cpu
      memory    = var.worker_memory
      essential = true

      # Mount EFS volume
      mountPoints = [
        {
          sourceVolume  = "worker-keys"
          containerPath = "/app/worker_keys"
          readOnly      = false
        }
      ]

      environment = [
        { name = "BACKEND_URL", value = "http://backend.valkra.local:3001" },
        { name = "RUST_LOG", value = "info" },
        { name = "STORAGE_TYPE", value = "s3" },
        { name = "STORAGE_BASE_PATH", value = "/app/worker_keys" }
      ]

      secrets = [
        { name = "REDIS_URL", valueFrom = var.secrets_arns.redis_url },
        { name = "OPENAI_API_KEY", valueFrom = var.secrets_arns.openai_api_key },
        { name = "ANTHROPIC_API_KEY", valueFrom = var.secrets_arns.anthropic_api_key },
        { name = "GOOGLE_API_KEY", valueFrom = var.secrets_arns.google_api_key }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = var.worker_log_group_name
          "awslogs-region"        = data.aws_region.current.name
          "awslogs-stream-prefix" = "worker"
        }
      }

      # No health check endpoint - worker processes jobs from queue
    }
  ])

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-worker-task"
  })
}

resource "aws_ecs_service" "worker" {
  name            = "${var.name_prefix}-worker"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.worker.arn
  desired_count   = 1

  capacity_provider_strategy {
    capacity_provider = aws_ecs_capacity_provider.main.name
    weight            = 100
  }

  # No load balancer - worker processes jobs from Redis queue

  deployment_configuration {
    maximum_percent         = 200
    minimum_healthy_percent = 100
  }

  enable_execute_command = true

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-worker-service"
  })

  depends_on = [aws_ecs_cluster_capacity_providers.main]
}
