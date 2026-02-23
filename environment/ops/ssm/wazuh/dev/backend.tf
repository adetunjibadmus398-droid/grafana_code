# environments/ops/compute/backend.tf

terraform {
  backend "s3" {
    bucket = "launch-legends-global-tf-state-bootstrap" # This MUST be an existing S3 bucket for Terraform state
    key    = "ops/compute/ssm/wazuh/dev/terraform.tfstate"            # Unique key for this specific environment's state file
    region = "us-east-1"                                # Your AWS region (must match your provider region)
    # Replaced 'dynamodb_table' with 'use_lockfile' for state locking
    use_lockfile = true # Enables DynamoDB for state locking (Terraform manages table name)
    encrypt      = true # Optional: Encrypt state file at rest
  }
}

# AWS Provider configuration for the compute module
provider "aws" {
  region = "us-east-1"
}
