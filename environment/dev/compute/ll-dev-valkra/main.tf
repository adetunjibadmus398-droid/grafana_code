#------------------------------------------------------------------------------
# Valkra - Development Environment
#------------------------------------------------------------------------------
# Thin wrapper that calls the shared ecs-app module
#------------------------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "valkra"
      Environment = "dev"
      ManagedBy   = "terraform"
    }
  }
}

#------------------------------------------------------------------------------
# ECS Application Module
#------------------------------------------------------------------------------

module "valkra" {
  source = "../../../../../launchlegends-aws-terraform-modules/ecs-app"

  # Core Configuration
  project     = "valkra"
  environment = "dev"

  # Network
  vpc_id                          = var.vpc_id
  vpc_cidr                        = var.vpc_cidr
  public_subnet_ids               = var.public_subnet_ids
  private_subnet_ids              = var.private_subnet_ids
  vpc_endpoints_security_group_id = var.vpc_endpoints_security_group_id

  # Domain
  domain_name        = var.domain_name
  frontend_subdomain = "app"
  backend_subdomain  = "api"

  # Containers
  containers = {
    backend = {
      cpu               = 1024
      memory            = 1792
      port              = 3001
      health_check_path = "/health"
      expose_to_alb     = true
      secrets           = ["MONGODB_URI", "OPENAI_API_KEY", "ANTHROPIC_API_KEY", "GOOGLE_API_KEY"]
      environment = {
        DEBUG_ENDPOINTS_ENABLED = "true"
        MAX_REQUEST_BODY_SIZE   = "10485760"
      }
    }
    frontend = {
      cpu               = 512
      memory            = 896
      port              = 3000
      health_check_path = "/"
      expose_to_alb     = true
      environment = {
        NODE_ENV = "production"
      }
    }
    worker = {
      cpu            = 512
      memory         = 896
      efs_mount_path = "/app/worker_keys"
      secrets        = ["OPENAI_API_KEY", "ANTHROPIC_API_KEY", "GOOGLE_API_KEY"]
      environment = {
        RUST_LOG = "info"
      }
    }
  }

  # EC2/ECS - Dev uses spot instances
  ecs_instance_type          = "t3a.medium"
  ecs_instance_type_fallback = "t3.medium"
  ecs_min_size               = 1
  ecs_max_size               = 1
  ecs_desired_size           = 1
  ecs_root_volume_size       = 100
  use_spot_instances         = true

  # Database - Dev uses small instances
  enable_rds                  = true
  rds_instance_class          = "db.t3.micro"
  rds_allocated_storage       = 20
  rds_db_name                 = "valkra"
  rds_username                = "postgres"
  rds_multi_az                = false
  rds_deletion_protection     = false
  rds_skip_final_snapshot     = true
  rds_backup_retention_period = 7

  # Redis
  enable_redis          = true
  redis_node_type       = "cache.t3.micro"
  redis_num_cache_nodes = 1

  # Storage
  enable_s3  = true
  enable_efs = true

  # Additional secrets (placeholders - update after apply)
  additional_secrets = {
    "database/mongodb-uri"  = "mongodb+srv://user:pass@cluster.mongodb.net/db"
    "llm/openai-api-key"    = "sk-placeholder"
    "llm/anthropic-api-key" = "sk-ant-placeholder"
    "llm/google-api-key"    = "placeholder"
  }

  # SSM Parameters
  ssm_parameters = {
    "cors-allowed-origins" = "https://app.dev.valkra.autheo.com"
    "rust-log"             = "info"
    "llm-providers"        = "openai,anthropic"
  }

  # Monitoring
  log_retention_days        = 14
  enable_container_insights = false

  tags = var.additional_tags
}
