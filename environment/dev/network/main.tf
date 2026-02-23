# environments/dev/network/main.tf
# This file defines the network infrastructure for the 'dev' environment.
# It calls the reusable 'vpc' module from the 'modules' directory.


# Call the 'vpc' module to create the dev VPC
module "network_vpc" {
  # Relative path from this file to the 'modules/vpc' directory
  source = "../../../modules/vpc"

  vpc_cidr             = var.vpc_cidr             # Passed from this module's variables
  environment_name     = var.environment_name     # Passed from this module's variables
  public_subnet_count  = 2                        # Specific count for dev network
  private_subnet_count = 2                        # Specific count for dev network
  enable_dns_hostnames = true                     # As per requirement
  enable_dns_support   = true                     # As per requirement
  tags                 = var.tags                 # Passed from this module's variables
}

# Elastic IP for NAT Gateway
resource "aws_eip" "nat" {
   domain = "vpc"
    tags = {
    Name = "dev_nat_gateway_eip"
  }
}

# NAT Gateway in Public Subnet
resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat.id
  subnet_id     = var.public_subnet1

  tags = {
    Name = "dev_nat_gateway"
  }
}

# Private Route Table using NAT
resource "aws_route_table" "private" {
  vpc_id = var.dev_vpc_id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat.id
  }

  tags = {
    Name = "private-route-table"
  }
}

# Associate Private Route Table to Subnet
resource "aws_route_table_association" "private" {
  subnet_id      = "subnet-0af057f25b30097a5"
  route_table_id = "rtb-067cb0102fecf6a82"
}

# S3 Gateway VPC Endpoint
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = var.dev_vpc_id
  service_name      = "com.amazonaws.${var.aws_region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids = [
    module.network_vpc.public_route_table_ids[0],
    module.network_vpc.private_route_table_ids[0],
    module.network_vpc.private_route_table_ids[1]
  ]

  tags = {
    Name = "dev-s3-endpoint"
  }
}

resource "aws_route" "private_to_nat" {
  route_table_id         = module.network_vpc.private_route_table_ids[0]
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat.id
}

resource "aws_security_group" "ssm_vpc_endpoint_sg" {
  name        = "dev-ssm-vpc-endpoint-sg"
  description = "Allow internal VPC traffic to VPC Endpoints"
  vpc_id      = var.dev_vpc_id

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "dev-ssm-vpc-endpoint-sg"
  }
}

resource "aws_vpc_endpoint" "ssm" {
  vpc_id              = var.dev_vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.ssm"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.private_subnet_ids
  security_group_ids  = [aws_security_group.ssm_vpc_endpoint_sg.id]
  private_dns_enabled = true
  tags = {
    Name = "dev-ssm-endpoint"
  }
}

resource "aws_vpc_endpoint" "ssmmessages" {
  vpc_id              = var.dev_vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.ssmmessages"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.private_subnet_ids
  security_group_ids  = [aws_security_group.ssm_vpc_endpoint_sg.id]
  private_dns_enabled = true
  tags = {
    Name = "dev-ssmmessages-endpoint"
  }
}

resource "aws_vpc_endpoint" "ec2messages" {
  vpc_id              = var.dev_vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.ec2messages"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.private_subnet_ids
  security_group_ids  = [aws_security_group.ssm_vpc_endpoint_sg.id]
  private_dns_enabled = true
  tags = {
    Name = "dev-ec2messages-endpoint"
  }
}


