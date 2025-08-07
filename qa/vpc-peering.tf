module "vpc_peering" {
  source                                    = "git::ssh://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//vpc/modules/vpc-peering?ref=vpc-v0.1.2"
  auto_accept                               = true
  requestor_allow_remote_vpc_dns_resolution = true
  acceptor_allow_remote_vpc_dns_resolution  = true
  requestor_vpc_id                          = module.vpc.vpc_id
  acceptor_vpc_id                           = "vpc-04c90232f7a7dacdb"
  create_timeout                            = "5m"
  update_timeout                            = "5m"
  delete_timeout                            = "10m"
}