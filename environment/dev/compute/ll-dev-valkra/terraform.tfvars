#------------------------------------------------------------------------------
# Valkra - Development Environment Values
#------------------------------------------------------------------------------

aws_region = "us-east-1"

# Existing VPC (ll-dev)
vpc_id   = "vpc-04c90232f7a7dacdb"
vpc_cidr = "10.10.0.0/16"

# Subnets
public_subnet_ids = [
  "subnet-04d22f1eac26d66c4", # us-east-1a
  "subnet-0a4297e98bb1bbc4d"  # us-east-1b
]

private_subnet_ids = [
  "subnet-0af057f25b30097a5", # us-east-1a
  "subnet-09bd3c3e0753dbfbb"  # us-east-1b
]

# VPC Endpoints SG (from dev/network/vpc-endpoints)
vpc_endpoints_security_group_id = "sg-0ea6341e51ff47ad8" # Update with actual SG ID

# Domain (DigitalOcean managed)
domain_name = "valkradev.autheo.com"

# Additional tags
additional_tags = {
  Team      = "devops"
  CostCenter = "VALKRA001"
}
