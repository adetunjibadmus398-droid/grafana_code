module "vpc_peering" {
  source                                    = "C:/repos/autheo-network/launchlegends-aws-terraform-modules/vpc/modules/vpc-peering?ref=vpc-v0.1.7"
  # VPC IDs
  requestor_vpc_id = module.vpc.vpc_id
  acceptor_vpc_id  = var.dev_vpc_id
  
  # Cross-account information
  acceptor_account_id = var.dev_account_id  # Add this variable
  acceptor_vpc_cidr   = "10.10.0.0/16"      # Dev VPC CIDR
  
  # Peering settings
  auto_accept = false  # MUST be false for cross-account
  
  requestor_allow_remote_vpc_dns_resolution = true
  acceptor_allow_remote_vpc_dns_resolution  = true
  
  # Timeouts
  create_timeout = "5m"
  update_timeout = "5m"
  delete_timeout = "10m"
  
  # Tags
  tag = {
    Name        = "VPC Peering between DEV and PROD"
    Environment = "prod"
  }
  
  # These aren't used in cross-account but required by module
  requestor_route_table_tags = {}
  acceptor_route_table_tags  = {}
}
