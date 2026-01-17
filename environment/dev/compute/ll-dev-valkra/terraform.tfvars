#------------------------------------------------------------------------------
# Valkra Development Environment Configuration
#------------------------------------------------------------------------------

# General
aws_region  = "us-east-1"
environment = "dev"
project     = "valkra"
owner       = "devops"

# Existing VPC Resources (ll-dev)
vpc_id = "vpc-04c90232f7a7dacdb"

public_subnet_ids = [
  "subnet-04d22f1eac26d66c4", # dev-vpc-public-us-east-1a (10.10.100.0/24)
  "subnet-0a4297e98bb1bbc4d"  # dev-vpc-public-us-east-1b (10.10.101.0/24)
]

private_subnet_ids = [
  "subnet-0af057f25b30097a5", # dev-vpc-private-us-east-1a (10.10.1.0/24)
  "subnet-09bd3c3e0753dbfbb"  # dev-vpc-private-us-east-1b (10.10.2.0/24)
]

nat_gateway_id  = "nat-05c486038311a2e75"
nat_gateway_eip = "18.235.150.236"

# Domain Configuration
domain_name        = "dev.valkra.autheo.com"
frontend_subdomain = "app"
backend_subdomain  = "api"

# ECS EC2 Configuration (Spot)
ecs_instance_type          = "t3a.medium"
ecs_instance_type_fallback = "t3.medium"
ecs_root_volume_size       = 100

# Database Configuration
rds_instance_class    = "db.t3.micro"
rds_allocated_storage = 20
rds_db_name           = "valkra"
rds_username          = "valkra_admin"

redis_node_type = "cache.t3.micro"

# Container Configuration (CPU units: 1024 = 1 vCPU)
backend_cpu    = 1024
backend_memory = 1792

frontend_cpu    = 512
frontend_memory = 896

worker_cpu    = 512
worker_memory = 896
