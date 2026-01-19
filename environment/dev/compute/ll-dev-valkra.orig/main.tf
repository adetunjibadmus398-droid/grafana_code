#------------------------------------------------------------------------------
# Valkra Development Environment - Main Orchestration
#------------------------------------------------------------------------------
# Location: launchlegends-aws-terraform-infra/dev/compute/ll-dev-valkra/
# Shared modules: ../../../../launchlegends-aws-terraform-modules/
#------------------------------------------------------------------------------

#------------------------------------------------------------------------------
# Security Groups - Using shared security_group module
#------------------------------------------------------------------------------

module "sg_alb" {
  source = "../../../../launchlegends-aws-terraform-modules/security_group"

  name        = "${local.name_prefix}-alb-sg"
  description = "Security group for Valkra ALB"
  vpc_id      = var.vpc_id

  ingress_with_cidr_blocks = [
    {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = "0.0.0.0/0"
      description = "HTTP from internet"
    },
    {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = "0.0.0.0/0"
      description = "HTTPS from internet"
    }
  ]

  egress_with_cidr_blocks = [
    {
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_blocks = local.vpc_cidr
      description = "All traffic to VPC"
    }
  ]

  tags = local.common_tags
}

module "sg_ecs" {
  source = "../../../../launchlegends-aws-terraform-modules/security_group"

  name        = "${local.name_prefix}-ecs-sg"
  description = "Security group for Valkra ECS EC2 instances"
  vpc_id      = var.vpc_id

  ingress_with_source_security_group_id = [
    {
      from_port                = 3000
      to_port                  = 3000
      protocol                 = "tcp"
      source_security_group_id = module.sg_alb.security_group_id
      description              = "Frontend from ALB"
    },
    {
      from_port                = 3001
      to_port                  = 3001
      protocol                 = "tcp"
      source_security_group_id = module.sg_alb.security_group_id
      description              = "Backend from ALB"
    }
  ]

  ingress_with_self = [
    {
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      description = "All traffic within ECS"
    }
  ]

  egress_with_cidr_blocks = [
    {
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_blocks = "0.0.0.0/0"
      description = "All outbound traffic"
    }
  ]

  tags = local.common_tags
}

module "sg_rds" {
  source = "../../../../launchlegends-aws-terraform-modules/security_group"

  name        = "${local.name_prefix}-rds-sg"
  description = "Security group for Valkra RDS PostgreSQL"
  vpc_id      = var.vpc_id

  ingress_with_source_security_group_id = [
    {
      from_port                = 5432
      to_port                  = 5432
      protocol                 = "tcp"
      source_security_group_id = module.sg_ecs.security_group_id
      description              = "PostgreSQL from ECS"
    }
  ]

  tags = local.common_tags
}

module "sg_redis" {
  source = "../../../../launchlegends-aws-terraform-modules/security_group"

  name        = "${local.name_prefix}-redis-sg"
  description = "Security group for Valkra ElastiCache Redis"
  vpc_id      = var.vpc_id

  ingress_with_source_security_group_id = [
    {
      from_port                = 6379
      to_port                  = 6379
      protocol                 = "tcp"
      source_security_group_id = module.sg_ecs.security_group_id
      description              = "Redis from ECS"
    }
  ]

  tags = local.common_tags
}

module "sg_efs" {
  source = "../../../../launchlegends-aws-terraform-modules/security_group"

  name        = "${local.name_prefix}-efs-sg"
  description = "Security group for Valkra EFS"
  vpc_id      = var.vpc_id

  ingress_with_source_security_group_id = [
    {
      from_port                = 2049
      to_port                  = 2049
      protocol                 = "tcp"
      source_security_group_id = module.sg_ecs.security_group_id
      description              = "NFS from ECS"
    }
  ]

  tags = local.common_tags
}

module "sg_vpc_endpoints" {
  source = "../../../../launchlegends-aws-terraform-modules/security_group"

  name        = "${local.name_prefix}-vpce-sg"
  description = "Security group for VPC Endpoints"
  vpc_id      = var.vpc_id

  ingress_with_cidr_blocks = [
    {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = local.vpc_cidr
      description = "HTTPS from VPC"
    }
  ]

  tags = local.common_tags
}

#------------------------------------------------------------------------------
# IAM Module - Local (no shared module available)
#------------------------------------------------------------------------------
module "iam" {
  source = "./iam"

  name_prefix = local.name_prefix

  tags = local.common_tags
}

#------------------------------------------------------------------------------
# ECR Module - Local
#------------------------------------------------------------------------------
module "ecr" {
  source = "./ecr"

  name_prefix = local.name_prefix

  tags = local.common_tags
}

#------------------------------------------------------------------------------
# S3 Bucket - Using shared s3 module
#------------------------------------------------------------------------------
module "s3_data" {
  source = "../../../../launchlegends-aws-terraform-modules/s3"

  bucket = "${local.name_prefix}-data"

  # Encryption with AWS managed key
  server_side_encryption_configuration = {
    rule = {
      apply_server_side_encryption_by_default = {
        sse_algorithm = "aws:kms"
      }
      bucket_key_enabled = true
    }
  }

  # Versioning
  versioning = {
    enabled = true
  }

  # Block public access
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true

  # Lifecycle rules
  lifecycle_rule = [
    {
      id      = "cleanup-old-versions"
      enabled = true

      noncurrent_version_expiration = {
        days = 30
      }
    }
  ]

  tags = local.common_tags
}

#------------------------------------------------------------------------------
# EFS Module - Local (worker keys storage)
#------------------------------------------------------------------------------
module "efs" {
  source = "./efs"

  name_prefix        = local.name_prefix
  private_subnet_ids = var.private_subnet_ids
  security_group_id  = module.sg_efs.security_group_id

  tags = local.common_tags
}

#------------------------------------------------------------------------------
# Database Module - Local (RDS + ElastiCache)
#------------------------------------------------------------------------------
module "database" {
  source = "./database"

  name_prefix        = local.name_prefix
  vpc_id             = var.vpc_id
  private_subnet_ids = var.private_subnet_ids

  # RDS Configuration
  rds_instance_class     = var.rds_instance_class
  rds_allocated_storage  = var.rds_allocated_storage
  rds_db_name            = var.rds_db_name
  rds_username           = var.rds_username
  rds_security_group_id  = module.sg_rds.security_group_id

  # Redis Configuration
  redis_node_type         = var.redis_node_type
  redis_security_group_id = module.sg_redis.security_group_id

  tags = local.common_tags
}

#------------------------------------------------------------------------------
# Secrets Module - Local
#------------------------------------------------------------------------------
module "secrets" {
  source = "./secrets"

  name_prefix = local.name_prefix

  # Database connection info
  rds_endpoint = module.database.rds_endpoint
  rds_db_name  = var.rds_db_name
  rds_username = var.rds_username
  rds_password = module.database.rds_password

  redis_endpoint = module.database.redis_endpoint

  # S3 bucket info
  s3_bucket_name = module.s3_data.s3_bucket_id

  # Domain info
  frontend_url = "https://${local.frontend_fqdn}"
  backend_url  = "https://${local.backend_fqdn}"

  tags = local.common_tags
}

#------------------------------------------------------------------------------
# ALB - Using shared alb module
#------------------------------------------------------------------------------
module "alb" {
  source = "../../../../launchlegends-aws-terraform-modules/alb"

  name               = "${local.name_prefix}-alb"
  load_balancer_type = "application"
  internal           = false

  vpc_id          = var.vpc_id
  subnets         = var.public_subnet_ids
  security_groups = [module.sg_alb.security_group_id]

  # Disable deletion protection for dev
  enable_deletion_protection = false

  # Don't create security group (we're using our own)
  create_security_group = false

  # Target Groups
  target_groups = {
    frontend = {
      name              = "${local.name_prefix}-frontend-tg"
      protocol          = "HTTP"
      port              = 3000
      target_type       = "instance"
      create_attachment = false

      health_check = {
        enabled             = true
        healthy_threshold   = 2
        unhealthy_threshold = 3
        timeout             = 5
        interval            = 30
        path                = "/"
        protocol            = "HTTP"
        matcher             = "200"
      }
    }

    backend = {
      name              = "${local.name_prefix}-backend-tg"
      protocol          = "HTTP"
      port              = 3001
      target_type       = "instance"
      create_attachment = false

      health_check = {
        enabled             = true
        healthy_threshold   = 2
        unhealthy_threshold = 3
        timeout             = 5
        interval            = 30
        path                = "/health"
        protocol            = "HTTP"
        matcher             = "200"
      }
    }
  }

  # Listeners
  listeners = {
    http = {
      port     = 80
      protocol = "HTTP"

      redirect = {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }

    https = {
      port            = 443
      protocol        = "HTTPS"
      ssl_policy      = "ELBSecurityPolicy-TLS13-1-2-2021-06"
      certificate_arn = module.acm.acm_certificate_arn

      # Default action - frontend
      forward = {
        target_group_key = "frontend"
      }

      rules = {
        # Route api.* to backend
        backend = {
          priority = 100

          conditions = [{
            host_header = {
              values = [local.backend_fqdn]
            }
          }]

          actions = [{
            type             = "forward"
            target_group_key = "backend"
          }]
        }

        # Route app.* to frontend
        frontend = {
          priority = 200

          conditions = [{
            host_header = {
              values = [local.frontend_fqdn]
            }
          }]

          actions = [{
            type             = "forward"
            target_group_key = "frontend"
          }]
        }
      }
    }
  }

  tags = local.common_tags
}

#------------------------------------------------------------------------------
# ACM Certificate - Local (DNS validation via DigitalOcean)
#------------------------------------------------------------------------------
module "acm" {
  source = "./acm"

  domain_name = var.domain_name

  tags = local.common_tags
}

#------------------------------------------------------------------------------
# Monitoring Module - Local
#------------------------------------------------------------------------------
module "monitoring" {
  source = "./monitoring"

  name_prefix = local.name_prefix

  tags = local.common_tags
}

#------------------------------------------------------------------------------
# VPC Endpoints - Local
#------------------------------------------------------------------------------
module "vpc_endpoints" {
  source = "./vpc-endpoints"

  name_prefix        = local.name_prefix
  vpc_id             = var.vpc_id
  private_subnet_ids = var.private_subnet_ids
  security_group_id  = module.sg_vpc_endpoints.security_group_id
  aws_region         = var.aws_region

  tags = local.common_tags
}

#------------------------------------------------------------------------------
# Compute Module - ECS Cluster, Services, Tasks
#------------------------------------------------------------------------------
module "compute" {
  source = "./compute"

  name_prefix        = local.name_prefix
  vpc_id             = var.vpc_id
  private_subnet_ids = var.private_subnet_ids

  # EC2 Configuration
  ecs_ami_id                 = data.aws_ssm_parameter.ecs_ami.value
  ecs_instance_type          = var.ecs_instance_type
  ecs_instance_type_fallback = var.ecs_instance_type_fallback
  ecs_root_volume_size       = var.ecs_root_volume_size
  ecs_security_group_id      = module.sg_ecs.security_group_id
  ecs_instance_profile_name  = module.iam.ecs_instance_profile_name

  # Container Configuration
  backend_cpu     = var.backend_cpu
  backend_memory  = var.backend_memory
  frontend_cpu    = var.frontend_cpu
  frontend_memory = var.frontend_memory
  worker_cpu      = var.worker_cpu
  worker_memory   = var.worker_memory

  # ECR Repositories
  backend_repository_url  = module.ecr.backend_repository_url
  frontend_repository_url = module.ecr.frontend_repository_url
  worker_repository_url   = module.ecr.worker_repository_url

  # Target Groups
  backend_target_group_arn  = module.alb.target_groups["backend"].arn
  frontend_target_group_arn = module.alb.target_groups["frontend"].arn

  # IAM Roles
  ecs_task_execution_role_arn = module.iam.ecs_task_execution_role_arn
  ecs_task_role_arn           = module.iam.ecs_task_role_arn

  # EFS
  efs_file_system_id = module.efs.file_system_id

  # Secrets
  secrets_arns = module.secrets.secrets_arns

  # Log Groups
  backend_log_group_name  = module.monitoring.backend_log_group_name
  frontend_log_group_name = module.monitoring.frontend_log_group_name
  worker_log_group_name   = module.monitoring.worker_log_group_name

  # Domain info for environment variables
  frontend_url = "https://${local.frontend_fqdn}"
  backend_url  = "https://${local.backend_fqdn}"

  tags = local.common_tags

  depends_on = [
    module.iam,
    module.ecr,
    module.efs,
    module.database,
    module.secrets,
    module.alb,
    module.monitoring,
    module.vpc_endpoints
  ]
}
