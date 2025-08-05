module "vpc" {
  source = "git::ssh://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//vpc/modules/vpc?ref=vpc-v0.1.0"

  name = var.name
  cidr = var.cidr

  azs                  = var.azs
  private_subnets      = var.private_subnets
  public_subnets       = var.public_subnets
  public_subnet_names  = var.public_subnet_names
  private_subnet_names = var.private_subnet_names


  enable_nat_gateway = var.enable_nat_gateway
  single_nat_gateway = var.single_nat_gateway


  tags = var.tags
}