module "vpc_endpoint" {
  source = "git::https://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//vpc/modules/vpc-endpoint?ref=vpc-v0.1.7"
  
  vpc_id = module.vpc.vpc_id
  
  endpoints = {
    # Gateway Endpoint (FREE)
    s3 = {
      service         = "s3"
      service_type    = "Gateway"
      route_table_ids = [
        data.aws_route_table.private.route_table_id, 
        data.aws_route_table.public.route_table_id
      ]
      tags = {
        Name = "prod-s3-endpoint"
      }
    }

    # ========================================
    # CRITICAL FOR EKS 
    # ========================================
    
    # STS - CRITICAL for IAM authentication (IRSA)
    sts = {
      service             = "sts"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      security_group_ids  = [module.interface_endpoint_security_group.security_group_id]
      tags = {
        Name = "prod-sts-endpoint"
      }
    }

    # EC2 - CRITICAL for EBS volume operations
    ec2 = {
      service             = "ec2"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      security_group_ids  = [module.interface_endpoint_security_group.security_group_id]
      tags = {
        Name = "prod-ec2-endpoint"
      }
    }

    # ECR API - Required for container image pulls
    ecr-api = {
      service             = "ecr.api"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      security_group_ids  = [module.interface_endpoint_security_group.security_group_id]
      tags = {
        Name = "prod-ecr-api-endpoint"
      }
    }

    # ECR DKR - Required for container image layers
    ecr-dkr = {
      service             = "ecr.dkr"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      security_group_ids  = [module.interface_endpoint_security_group.security_group_id]
      tags = {
        Name = "prod-ecr-dkr-endpoint"
      }
    }

    # CloudWatch Logs - For container logging
    logs = {
      service             = "logs"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      security_group_ids  = [module.interface_endpoint_security_group.security_group_id]
      tags = {
        Name = "prod-logs-endpoint"
      }
    }

  
    # SSM - For Session Manager access
    ssm = {
      service             = "ssm"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      security_group_ids  = [module.interface_endpoint_security_group.security_group_id]
      tags = {
        Name = "prod-ssm-endpoint"
      }
    }

    # EC2 Messages - For SSM
    ec2messages = {
      service             = "ec2messages"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      security_group_ids  = [module.interface_endpoint_security_group.security_group_id]
      tags = {
        Name = "prod-ec2messages-endpoint"
      }
    }

    # SSM Messages - For SSM
    ssmmessages = {
      service             = "ssmmessages"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      security_group_ids  = [module.interface_endpoint_security_group.security_group_id]
      tags = {
        Name = "prod-ssmmessages-endpoint"
      }
    }
  }
}