module "simple_bucket" {
  source = "git::ssh://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//s3?ref=s3-v0.1.0"

  bucket = "qa-operations-ll"

  force_destroy = true

  versioning = {
    status     = true
    mfa_delete = false
  }

  tags = {
    Name        = "qa-operations-ll"
    Environment = "qa"
    ManagedBy   = "terraform"
    CostCenter  = "QA001"
    Project     = "Autheo"
  }
}