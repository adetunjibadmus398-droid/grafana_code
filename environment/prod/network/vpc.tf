module "vpc" {
  source = "git::https://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//vpc/modules/vpc?ref=vpc-v0.1.7"

  name = var.name
  cidr = var.cidr

  azs              = var.azs
  private_subnets  = var.private_subnets
  public_subnets   = var.public_subnets
  database_subnets = var.database_subnets

  public_subnet_names   = var.public_subnet_names
  private_subnet_names  = var.private_subnet_names
  database_subnet_names = var.database_subnet_names

  enable_nat_gateway = var.enable_nat_gateway
  single_nat_gateway = var.single_nat_gateway

  # Enable DNS settings (required for VPC endpoints)
  enable_dns_hostnames = true
  enable_dns_support   = true

  # Create database subnet group
  create_database_subnet_group = var.create_database_subnet_group

  # EKS-specific tags for public subnets
  public_subnet_tags = {
    "kubernetes.io/role/elb"                   = "1"
    "kubernetes.io/cluster/autheo-prod-eks-01" = "shared"
  }

  # EKS-specific tags for private subnets
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb"          = "1"
    "kubernetes.io/cluster/autheo-prod-eks-01" = "shared"
  }

  tags = var.tags
}