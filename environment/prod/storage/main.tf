module "simple_bucket" {
  source = "C:/repos/autheo-network/launchlegends-aws-terraform-modules/s3?ref=s3-v0.1.0"

  bucket = "prod-operations-ll"

  force_destroy = true

  versioning = {
    status     = true
    mfa_delete = false
  }

  tags = {
    Name        = "prod-operations-ll"
    Environment = "prod"
    ManagedBy   = "terraform"
    CostCenter  = "PROD001"
    Project     = "Autheo"
  }
}