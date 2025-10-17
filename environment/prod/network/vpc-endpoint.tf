module "vpc_endpoint" {
  source = "git::ssh://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//vpc/modules/vpc-endpoint?ref=vpc-v0.1.7"
  vpc_id = module.vpc.vpc_id
  endpoints = {
    qa-s3-endpoint = {
      service         = "s3"
      service_type    = "Gateway"
      route_table_ids = [data.aws_route_table.private.route_table_id, data.aws_route_table.public.route_table_id]
      tag = {
        Name = "prod-s3-endpoint"
      }
    },
    qa-ssm-endpoint = {
      service            = "ssm"
      subnet_ids         = module.vpc.private_subnets
      security_group_ids = [module.interface_endpoint_security_group.security_group_id]
    },
    qa-ec2messages-endpoint = {
      service            = "ec2messages"
      subnet_ids         = module.vpc.private_subnets
      security_group_ids = [module.interface_endpoint_security_group.security_group_id]
    },
    qa-ssmmessages-endpoint = {
      service            = "ssmmessages"
      subnet_ids         = module.vpc.private_subnets
      security_group_ids = [module.interface_endpoint_security_group.security_group_id]
    }
  }
}