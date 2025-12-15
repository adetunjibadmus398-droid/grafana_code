module "interface_endpoint_security_group" {
  source = "git::https://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//security_group?ref=security_group-v0.1.0"

  name        = "interface_endpoint_security_group"
  description = "Security group for interface_endpoint_security_group with HTTPS ports open within VPC"
  vpc_id      = module.vpc.vpc_id

  ingress_with_cidr_blocks = [
    {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      description = "interface_endpoint_security_group_ports"
      cidr_blocks = "10.16.0.0/16"
    },
  ]
}