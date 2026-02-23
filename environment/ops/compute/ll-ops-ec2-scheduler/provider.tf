provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Environment = "ops"
      Project     = "ec2-scheduler"
    }
  }
}