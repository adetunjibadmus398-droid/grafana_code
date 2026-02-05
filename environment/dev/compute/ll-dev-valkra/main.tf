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

# IP Whitelist - only these IPs can access the ALB
  alb_allowed_cidrs = [
    "108.224.110.6/32",   # Yezhen
  ]

  # Domain
  domain_name        = var.domain_name
  frontend_subdomain = "app"
  backend_subdomain  = "api"

  # Containers - matching docker-compose.yml env var names
  containers = {
    backend = {
      cpu               = 1024
      memory            = 1792
      port              = 3001
      health_check_path = "/health"
      expose_to_alb     = true
      # Secrets injected as env vars (names must match what app expects)
      secrets = [
        "DATABASE__POSTGRES_URL",  # Maps to /valkra/dev/database-postgres-url
        "DATABASE__REDIS_URL",     # Maps to /valkra/dev/database-redis-url  
        "DATABASE__MONGODB_URL",   # Maps to /valkra/dev/database-mongodb-url
        "JWT_SECRET",
        "CSRF_SECRET",
        "OPENAI_API_KEY",
        "ANTHROPIC_API_KEY",
        "GOOGLE_API_KEY"
      ]
      environment = {
        ENVIRONMENT             = "development"
        DEBUG_ENDPOINTS_ENABLED = "true"
        MAX_REQUEST_BODY_SIZE   = "104857600"
        CORS_ALLOWED_ORIGINS    = "https://app.valkradev.autheo.com,https://api.valkradev.autheo.com"
        LLM_PROVIDERS           = "openai,anthropic,google"
        ORCHESTRATOR_LLM_PROVIDER = "openai"
        OPENAI_MODEL            = "gpt-4o"
        VALKRA_LOG_FORMAT       = "json"
      }
    }
    frontend = {
      cpu               = 512
      memory            = 896
      port              = 3000
      health_check_path = "/"
      expose_to_alb     = true
      environment = {
        NODE_ENV             = "production"
        NEXT_PUBLIC_API_URL  = "https://api.valkradev.autheo.com"
        BACKEND_URL          = "http://localhost:3001"  # Same EC2 instance
      }
    }
    worker = {
      cpu            = 512
      memory         = 896
      efs_mount_path = "/app/keys"
      secrets = [
        "DATABASE__REDIS_URL",
        "OPENAI_API_KEY",
        "ANTHROPIC_API_KEY",
        "GOOGLE_API_KEY"
      ]
      environment = {
        RUST_LOG     = "valkra_worker=info,processing_trace=info"
        BACKEND_URL  = "http://localhost:3001"  # Same EC2 instance
        STORAGE_TYPE = "s3"
        WORKER_ID    = "worker-valkra-dev-01"
        LLM_PROVIDERS = "openai,anthropic,google"
        ORCHESTRATOR_LLM_PROVIDER = "openai"
        OPENAI_MODEL  = "gpt-4o"
        ANTHROPIC_MODEL = "claude-sonnet-4-20250514"
        GOOGLE_MODEL  = "gemini-2.5-flash-preview-05-20"
      }
    }
  }

  # EC2/ECS - Dev uses spot instances
  ecs_instance_type          = "t3a.medium"
  ecs_instance_type_fallback = "t3.medium"
  key_pair_name              = "dev-key"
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
