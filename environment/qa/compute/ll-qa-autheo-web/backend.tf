terraform {
  backend "s3" {
    # Replace with the bucket and table names created in the 'global' deployment
    bucket         = "launch-legends-global-tf-state-bootstrap" # Updated name
    key            = "qa/compute/ll-qa-autheo-web/terraform.tfstate"                               # Specific path for dev's network state
    region         = "us-east-1"                                # Must match the region where the global bucket is
    dynamodb_table = "launch-legends-global-tf-state-bootstrap" # Updated name
    encrypt        = true
  }
}