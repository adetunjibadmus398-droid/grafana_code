name = "prod-vpc"

cidr = "10.16.0.0/16"

azs = ["us-east-1a", "us-east-1b", ]

private_subnets = ["10.16.2.0/24", "10.16.3.0/24", ]

public_subnets = ["10.16.0.0/24", "10.16.1.0/24"]

public_subnet_names = ["prod-vpc-public-us-east-1a", "prod-vpc-public-us-east-1b"]

private_subnet_names = ["prod-vpc-private-us-east-1a", "prod-vpc-private-us-east-1b"]


enable_nat_gateway = true

single_nat_gateway = true

tags = {
  CostCenter   = "PROD001"
  Terraform    = "true"
  Environment  = "prod"
  ManagedBy    = "Terraform"
  Organization = "Launch Legends"
}