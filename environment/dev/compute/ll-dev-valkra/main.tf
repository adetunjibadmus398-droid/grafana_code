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
    "206.112.130.138/32", # Yezhen Travel
    "143.44.165.164/32",  # Jonathan
    "171.49.139.42/32",   # Tushar
    "192.30.252.0/22",    # Git Webhook
    "185.199.108.0/22",   # Git Webhook
    "140.82.112.0/20",    # Git Webhook
    "143.55.64.0/20"      # Git Webhook
  ]

  # Domain
  domain_name        = var.domain_name
  frontend_subdomain = "app"
  backend_subdomain  = "api"

  # Containers - matching docker-compose.yml env var names
containers = {
    backend = {
      image             = "backend"
      port              = 3001
      cpu               = 512
      memory            = 1024
      health_check_path = "/health"
      expose_to_alb     = true

      environment = {
        SERVER__HOST              = "0.0.0.0"
        SERVER__PORT              = "3001"
        S3_REGION                 = "us-east-1"
        CORS_ALLOWED_ORIGINS      = "https://app.valkradev.autheo.com"
        MAX_REQUEST_BODY_SIZE     = "104857600"
        EMAIL__PROVIDER           = "sendgrid"
        EMAIL__ENABLED            = "true"
        EMAIL__FROM_EMAIL         = "noreply@valkra.ai"
        EMAIL__FROM_NAME          = "Valkra"
        FRONTEND_URL              = "https://app.valkradev.autheo.com"
        OAUTH_REDIRECT_BASE_URL   = "https://app.valkradev.autheo.com"
        GITHUB_APP__APP_BASE_URL  = "https://app.valkradev.autheo.com"
        GITHUB_APP__APP_SLUG      = "valkra-devmode"
        ENVIRONMENT               = "development"
        DEBUG_ENDPOINTS_ENABLED   = "false"
        VALKRA_LOG_FORMAT         = "pretty"
      }

      secrets = []
    }

    frontend = {
      image             = "frontend"
      port              = 3000
      cpu               = 256
      memory            = 512
      health_check_path = "/"
      expose_to_alb     = true

      environment = {
        NEXT_PUBLIC_DEBUG              = "false"
        NEXT_PUBLIC_API_URL            = "https://api.valkradev.autheo.com"
        BACKEND_URL                    = "http://localhost:3001"
        NEXT_PUBLIC_TURNSTILE_SITE_KEY = "0x4AAAAAACNvmFre-juO1ztc"
        NEXT_PUBLIC_GITHUB_APP_SLUG    = "valkra-devmode"
      }

      secrets = []
    }

    worker = {
      image             = "worker"
      port              = null
      cpu               = 512
      memory            = 1024
      health_check_path = null
      expose_to_alb     = false

      environment = {
        WORKER_ID                  = "worker-dev-valkra-01"
        STORAGE_TYPE               = "s3"
        LLM_PROVIDERS              = "openrouter"
        ORCHESTRATOR_LLM_PROVIDER  = "openrouter"
        OPENROUTER_MODEL           = "anthropic/claude-sonnet-4"
      }

      secrets = []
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
