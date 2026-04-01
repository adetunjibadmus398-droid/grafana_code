terraform {
  backend "s3" {
    bucket         = "grafana-tf-state-bootstrap"
    key            = "terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "tcb-devops-state-lock-table"
  }
}
