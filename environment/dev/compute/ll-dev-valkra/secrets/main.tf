#------------------------------------------------------------------------------
# Secrets Module - AWS Secrets Manager
#------------------------------------------------------------------------------

#------------------------------------------------------------------------------
# Database Secrets
#------------------------------------------------------------------------------

resource "aws_secretsmanager_secret" "postgres_url" {
  name        = "/valkra/dev/database/postgres-url"
  description = "Valkra PostgreSQL connection URL"

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "postgres_url" {
  secret_id = aws_secretsmanager_secret.postgres_url.id
  secret_string = "postgresql://${var.rds_username}:${var.rds_password}@${var.rds_endpoint}/${var.rds_db_name}"
}

resource "aws_secretsmanager_secret" "redis_url" {
  name        = "/valkra/dev/database/redis-url"
  description = "Valkra Redis connection URL"

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "redis_url" {
  secret_id     = aws_secretsmanager_secret.redis_url.id
  secret_string = "redis://${var.redis_endpoint}:6379"
}

# MongoDB Atlas - placeholder (to be filled manually)
resource "aws_secretsmanager_secret" "mongodb_uri" {
  name        = "/valkra/dev/database/mongodb-uri"
  description = "Valkra MongoDB Atlas connection URI"

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "mongodb_uri" {
  secret_id     = aws_secretsmanager_secret.mongodb_uri.id
  secret_string = "mongodb+srv://valkra_app:PLACEHOLDER@cluster.xxxxx.mongodb.net/valkra?retryWrites=true&w=majority"

  lifecycle {
    ignore_changes = [secret_string]
  }
}

#------------------------------------------------------------------------------
# Auth Secrets
#------------------------------------------------------------------------------

resource "random_password" "jwt_secret" {
  length  = 64
  special = false
}

resource "random_password" "csrf_secret" {
  length  = 64
  special = false
}

resource "aws_secretsmanager_secret" "jwt_secret" {
  name        = "/valkra/dev/auth/jwt-secret"
  description = "Valkra JWT signing secret"

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "jwt_secret" {
  secret_id     = aws_secretsmanager_secret.jwt_secret.id
  secret_string = random_password.jwt_secret.result
}

resource "aws_secretsmanager_secret" "csrf_secret" {
  name        = "/valkra/dev/auth/csrf-secret"
  description = "Valkra CSRF protection secret"

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "csrf_secret" {
  secret_id     = aws_secretsmanager_secret.csrf_secret.id
  secret_string = random_password.csrf_secret.result
}

#------------------------------------------------------------------------------
# LLM API Keys - Placeholders (to be filled manually)
#------------------------------------------------------------------------------

resource "aws_secretsmanager_secret" "openai_api_key" {
  name        = "/valkra/dev/llm/openai-api-key"
  description = "OpenAI API key"

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "openai_api_key" {
  secret_id     = aws_secretsmanager_secret.openai_api_key.id
  secret_string = "sk-PLACEHOLDER"

  lifecycle {
    ignore_changes = [secret_string]
  }
}

resource "aws_secretsmanager_secret" "anthropic_api_key" {
  name        = "/valkra/dev/llm/anthropic-api-key"
  description = "Anthropic API key"

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "anthropic_api_key" {
  secret_id     = aws_secretsmanager_secret.anthropic_api_key.id
  secret_string = "sk-ant-PLACEHOLDER"

  lifecycle {
    ignore_changes = [secret_string]
  }
}

resource "aws_secretsmanager_secret" "google_api_key" {
  name        = "/valkra/dev/llm/google-api-key"
  description = "Google API key"

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "google_api_key" {
  secret_id     = aws_secretsmanager_secret.google_api_key.id
  secret_string = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [secret_string]
  }
}

#------------------------------------------------------------------------------
# SSM Parameters (Non-sensitive configuration)
#------------------------------------------------------------------------------

resource "aws_ssm_parameter" "s3_bucket" {
  name  = "/valkra/dev/s3-bucket"
  type  = "String"
  value = var.s3_bucket_name

  tags = var.tags
}

resource "aws_ssm_parameter" "s3_region" {
  name  = "/valkra/dev/s3-region"
  type  = "String"
  value = "us-east-1"

  tags = var.tags
}

resource "aws_ssm_parameter" "cors_allowed_origins" {
  name  = "/valkra/dev/cors-allowed-origins"
  type  = "String"
  value = var.frontend_url

  tags = var.tags
}

resource "aws_ssm_parameter" "backend_url" {
  name  = "/valkra/dev/backend-url"
  type  = "String"
  value = var.backend_url

  tags = var.tags
}

resource "aws_ssm_parameter" "rust_log" {
  name  = "/valkra/dev/rust-log"
  type  = "String"
  value = "info"

  tags = var.tags
}

resource "aws_ssm_parameter" "llm_providers" {
  name  = "/valkra/dev/llm-providers"
  type  = "String"
  value = "openai,anthropic"

  tags = var.tags
}
