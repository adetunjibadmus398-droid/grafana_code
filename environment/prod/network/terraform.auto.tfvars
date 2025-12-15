name = "prod-vpc"

cidr = "10.16.0.0/16"

azs = ["us-east-1a", "us-east-1b", "us-east-1c"]

private_subnets = ["10.16.2.0/24", "10.16.3.0/24", "10.16.5.0/24"]

public_subnets = ["10.16.0.0/24", "10.16.1.0/24", "10.16.4.0/24"]

public_subnet_names = [
  "prod-vpc-public-us-east-1a", 
  "prod-vpc-public-us-east-1b",
  "prod-vpc-public-us-east-1c"
]

private_subnet_names = [
  "prod-vpc-private-us-east-1a", 
  "prod-vpc-private-us-east-1b",
  "prod-vpc-private-us-east-1c"
]

# Optional: Add database subnets
database_subnets = ["10.16.10.0/24", "10.16.11.0/24", "10.16.12.0/24"]

database_subnet_names = [
  "prod-vpc-database-us-east-1a",
  "prod-vpc-database-us-east-1b",
  "prod-vpc-database-us-east-1c"
]

enable_nat_gateway = true

single_nat_gateway = true

tags = {
  CostCenter   = "PROD001"
  Terraform    = "true"
  Environment  = "prod"
  ManagedBy    = "Terraform"
  Organization = "Launch Legends"
}