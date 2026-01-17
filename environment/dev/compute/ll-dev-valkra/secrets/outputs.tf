output "secrets_arns" {
  description = "Map of secret ARNs"
  value = {
    postgres_url     = aws_secretsmanager_secret.postgres_url.arn
    redis_url        = aws_secretsmanager_secret.redis_url.arn
    mongodb_uri      = aws_secretsmanager_secret.mongodb_uri.arn
    jwt_secret       = aws_secretsmanager_secret.jwt_secret.arn
    csrf_secret      = aws_secretsmanager_secret.csrf_secret.arn
    openai_api_key   = aws_secretsmanager_secret.openai_api_key.arn
    anthropic_api_key = aws_secretsmanager_secret.anthropic_api_key.arn
    google_api_key   = aws_secretsmanager_secret.google_api_key.arn
  }
}

output "ssm_parameters" {
  description = "Map of SSM parameter names"
  value = {
    s3_bucket            = aws_ssm_parameter.s3_bucket.name
    s3_region            = aws_ssm_parameter.s3_region.name
    cors_allowed_origins = aws_ssm_parameter.cors_allowed_origins.name
    backend_url          = aws_ssm_parameter.backend_url.name
    rust_log             = aws_ssm_parameter.rust_log.name
    llm_providers        = aws_ssm_parameter.llm_providers.name
  }
}
