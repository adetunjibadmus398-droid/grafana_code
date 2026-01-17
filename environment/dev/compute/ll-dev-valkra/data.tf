#------------------------------------------------------------------------------
# Data Sources - Existing Resources
#------------------------------------------------------------------------------

# Current AWS Account
data "aws_caller_identity" "current" {}

# Current Region
data "aws_region" "current" {}

# Existing VPC
data "aws_vpc" "dev" {
  id = var.vpc_id
}

# Existing Public Subnets
data "aws_subnet" "public" {
  for_each = toset(var.public_subnet_ids)
  id       = each.value
}

# Existing Private Subnets
data "aws_subnet" "private" {
  for_each = toset(var.private_subnet_ids)
  id       = each.value
}

#------------------------------------------------------------------------------
# ECS Optimized AMI
#------------------------------------------------------------------------------
data "aws_ssm_parameter" "ecs_ami" {
  name = "/aws/service/ecs/optimized-ami/amazon-linux-2023/recommended/image_id"
}

#------------------------------------------------------------------------------
# Existing VPC Endpoints (for reference)
#------------------------------------------------------------------------------
data "aws_vpc_endpoint" "s3" {
  vpc_id       = var.vpc_id
  service_name = "com.amazonaws.${var.aws_region}.s3"
}
