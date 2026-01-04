# Get all private route tables if using one NAT per AZ
data "aws_route_tables" "private" {
  vpc_id = module.vpc.vpc_id
  
  tags = {
    Name = "*private*"
  }
}


# For single NAT gateway, current approach is fine
data "aws_route_table" "public" {
  subnet_id = element(module.vpc.public_subnets, 0)
}

data "aws_route_table" "private" {
  subnet_id = element(module.vpc.private_subnets, 0)
}

