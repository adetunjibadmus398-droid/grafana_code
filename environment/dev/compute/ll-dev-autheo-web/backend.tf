# environments/dev/storage/backend.tf
# Configures the remote backend for the 'dev' environment's storage state file.

terraform {
  backend "s3" {
    # Replace with the bucket and table names created in the 'global' deployment
    bucket         = "launch-legends-global-tf-state-bootstrap" # Global state bucket
    key            = "dev/compute/ll-dev-autheo-web/terraform.tfstate"            # Specific path for dev's storage state
    region         = "us-east-1"                                # Must match the region where the global bucket is
    dynamodb_table = "launch-legends-global-tf-state-bootstrap" # Global lock table
    encrypt        = true
  }
}