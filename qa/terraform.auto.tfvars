name = "qa-vpc"

cidr = "10.2.0.0/16"

azs                  = ["us-east-1a", "us-east-1b", ]

private_subnets      = ["10.2.2.0/24", "10.2.3.0/24", ]

public_subnets       = ["10.2.0.0/24", "10.2.1.0/24"]

public_subnet_names  = ["qa-vpc-public-us-east-1a", "qa-vpc-public-us-east-1b"]

private_subnet_names = ["qa-vpc-private-us-east-1a", "qa-vpc-private-us-east-1b"]


enable_nat_gateway = true

single_nat_gateway = true

tags = {
  CostCenter   = "QA001"
  Terraform    = "true"
  Environment  = "qa"
  ManagedBy    = "Terraform"
  Organization = "Launch Legends"
}