# environments/ops/dev/monitoring/grafana/backend.tf

terraform {
  backend "s3" {
    bucket       = "launch-legends-global-tf-state-bootstrap"
    key          = "ops/dev/monitoring/grafana/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true # Enables DynamoDB for state locking (Terraform manages table name)
    encrypt      = true # Optional: Encrypt state file at rest
  }
}
