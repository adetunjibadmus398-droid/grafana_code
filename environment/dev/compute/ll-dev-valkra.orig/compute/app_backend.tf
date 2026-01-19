#------------------------------------------------------------------------------
# Backend Service - Rust API (port 3001)
#------------------------------------------------------------------------------

resource "aws_ecs_task_definition" "backend" {
  family                   = "${var.name_prefix}-backend"
  network_mode             = "bridge"
  requires_compatibilities = ["EC2"]
  execution_role_arn       = var.ecs_task_execution_role_arn
  task_role_arn            = var.ecs_task_role_arn

  container_definitions = jsonencode([
    {
      name      = "backend"
      image     = "${var.backend_repository_url}:latest"
      cpu       = var.backend_cpu
      memory    = var.backend_memory
      essential = true

      portMappings = [
        {
          containerPort = 3001
          hostPort      = 3001
          protocol      = "tcp"
        }
      ]

      environment = [
        { name = "SERVER__HOST", value = "0.0.0.0" },
        { name = "SERVER__PORT", value = "3001" },
        { name = "ENVIRONMENT", value = "development" },
        { name = "DEBUG_ENDPOINTS_ENABLED", value = "true" },
        { name = "MAX_REQUEST_BODY_SIZE", value = "10485760" },
        { name = "STORAGE_TYPE", value = "s3" }
      ]

      secrets = [
        { name = "DATABASE__POSTGRES_URL", valueFrom = var.secrets_arns.postgres_url },
        { name = "DATABASE__REDIS_URL", valueFrom = var.secrets_arns.redis_url },
        { name = "DATABASE__MONGODB_URI", valueFrom = var.secrets_arns.mongodb_uri },
        { name = "JWT_SECRET", valueFrom = var.secrets_arns.jwt_secret },
        { name = "CSRF_SECRET", valueFrom = var.secrets_arns.csrf_secret }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = var.backend_log_group_name
          "awslogs-region"        = data.aws_region.current.name
          "awslogs-stream-prefix" = "backend"
        }
      }

      healthCheck = {
        command     = ["CMD-SHELL", "curl -f http://localhost:3001/health || exit 1"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 60
      }
    }
  ])

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-backend-task"
  })
}

resource "aws_ecs_service" "backend" {
  name            = "${var.name_prefix}-backend"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.backend.arn
  desired_count   = 1

  capacity_provider_strategy {
    capacity_provider = aws_ecs_capacity_provider.main.name
    weight            = 100
    base              = 1
  }

  load_balancer {
    target_group_arn = var.backend_target_group_arn
    container_name   = "backend"
    container_port   = 3001
  }

  # Service discovery
  service_registries {
    registry_arn = aws_service_discovery_service.backend.arn
  }

  deployment_configuration {
    maximum_percent         = 200
    minimum_healthy_percent = 100
  }

  enable_execute_command = true

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-backend-service"
  })

  depends_on = [aws_ecs_cluster_capacity_providers.main]
}

resource "aws_service_discovery_service" "backend" {
  name = "backend"

  dns_config {
    namespace_id = aws_service_discovery_private_dns_namespace.main.id

    dns_records {
      ttl  = 10
      type = "SRV"
    }

    routing_policy = "MULTIVALUE"
  }

  health_check_custom_config {
    failure_threshold = 1
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-backend-discovery"
  })
}
