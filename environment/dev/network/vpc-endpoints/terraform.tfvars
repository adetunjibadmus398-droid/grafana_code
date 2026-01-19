#------------------------------------------------------------------------------
# VPC Endpoints - Dev Environment
#------------------------------------------------------------------------------

name_prefix = "dev"
aws_region  = "us-east-1"

# Existing VPC
vpc_id   = "vpc-04c90232f7a7dacdb"
vpc_cidr = "10.10.0.0/16"

# Private subnets
private_subnet_ids = [
  "subnet-0af057f25b30097a5",
  "subnet-09bd3c3e0753dbfbb"
]

tags = {
  Team       = "devops"
  CostCenter = "VALKRA001"

}
