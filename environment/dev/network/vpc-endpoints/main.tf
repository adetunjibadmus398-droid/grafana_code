#------------------------------------------------------------------------------
# VPC Endpoints for ECS Infrastructure
#------------------------------------------------------------------------------
# Creates MISSING VPC endpoints required for ECS
# 
# Already exist (not managed here):
#   - s3 (Gateway)
#   - ssm
#   - ssmmessages  
#   - ec2messages
#   - sts
#   - ec2
#------------------------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment = var.name_prefix
      ManagedBy   = "terraform"
    }
  }
}

#------------------------------------------------------------------------------
# Security Group for VPC Endpoints
#------------------------------------------------------------------------------
module "sg_vpc_endpoints" {
  source = "../../../../../launchlegends-aws-terraform-modules/security_group"

  name        = "ll-${var.name_prefix}-vpce-sg"
  description = "Security group for VPC Endpoints"
  vpc_id      = var.vpc_id

  use_name_prefix = false

  ingress_with_cidr_blocks = [
    {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = var.vpc_cidr
      description = "HTTPS from VPC"
    }
  ]

  tags = var.tags
}

#------------------------------------------------------------------------------
# ECR API Endpoint (MISSING - required for ECS)
#------------------------------------------------------------------------------
resource "aws_vpc_endpoint" "ecr_api" {
  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.ecr.api"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.private_subnet_ids
  security_group_ids  = [module.sg_vpc_endpoints.security_group_id]
  private_dns_enabled = true

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-ecr-api-endpoint"
  })
}

#------------------------------------------------------------------------------
# ECR DKR Endpoint (MISSING - required for Docker image pulls)
#------------------------------------------------------------------------------
resource "aws_vpc_endpoint" "ecr_dkr" {
  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.ecr.dkr"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.private_subnet_ids
  security_group_ids  = [module.sg_vpc_endpoints.security_group_id]
  private_dns_enabled = true

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-ecr-dkr-endpoint"
  })
}

#------------------------------------------------------------------------------
# CloudWatch Logs Endpoint (MISSING - required for container logging)
#------------------------------------------------------------------------------
resource "aws_vpc_endpoint" "logs" {
  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.logs"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.private_subnet_ids
  security_group_ids  = [module.sg_vpc_endpoints.security_group_id]
  private_dns_enabled = true

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-logs-endpoint"
  })
}

#------------------------------------------------------------------------------
# Secrets Manager Endpoint (MISSING - required for secrets injection)
#------------------------------------------------------------------------------
resource "aws_vpc_endpoint" "secretsmanager" {
  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.secretsmanager"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.private_subnet_ids
  security_group_ids  = [module.sg_vpc_endpoints.security_group_id]
  private_dns_enabled = true

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-secretsmanager-endpoint"
  })
}
