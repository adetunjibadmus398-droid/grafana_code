module "vpc_peering" {
  source                                    = "git::ssh://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//vpc/modules/vpc-peering?ref=vpc-v0.1.7"
  auto_accept                               = var.auto_accept
  requestor_allow_remote_vpc_dns_resolution = var.requestor_allow_remote_vpc_dns_resolution
  acceptor_allow_remote_vpc_dns_resolution  = var.acceptor_allow_remote_vpc_dns_resolution
  requestor_vpc_id                          = module.vpc.vpc_id
  acceptor_vpc_id                           = data.aws_vpc.dev.id
  create_timeout                            = var.create_timeout
  update_timeout                            = var.update_timeout
  delete_timeout                            = var.delete_timeout
  tag                                       = var.tag
}