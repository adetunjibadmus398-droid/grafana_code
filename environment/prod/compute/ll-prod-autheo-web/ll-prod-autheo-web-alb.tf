module "alb" {
  source = "C:/repos/autheo-network/launchlegends-aws-terraform-modules/alb?ref=alb-v0.1.0"

  name    = "ll-prod-autheo-web-alb"
  vpc_id  = data.aws_vpc.existing.id
  subnets = data.aws_subnets.public.ids

  create_security_group = false

  security_groups = [module.autheo_alb_sg.security_group_id]

  listeners = {
    ex-http-https-redirect = {
      port     = 80
      protocol = "HTTP"
      redirect = {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
    ex-https = {
      port            = 443
      protocol        = "HTTPS"
      certificate_arn = "arn:aws:acm:us-east-1:134857759015:certificate/6b234705-260f-4600-9641-7498af67f65c"

      forward = {
        target_group_key = "ex-instance"
      }
    }
  }

  target_groups = {
    ex-instance = {
      name        = "ll-prod-autheo-web-tg"
      protocol    = "HTTP"
      port        = 80
      target_type = "instance"
      target_id   = module.ec2_instance.id
    }
  }

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
    Project     = "Autheo"
    Name        = "ll-prod-autheo-web-alb"
  }
}



module "autheo_alb_sg" {
  source = "C:/repos/autheo-network/launchlegends-aws-terraform-modules/security_group?ref=security_group-v0.1.0"

  name            = "ll-prod-autheo-web-alb-sg"
  description     = "Security group for ll-prod-autheo-web-ALB"
  vpc_id          = data.aws_vpc.existing.id
  use_name_prefix = false

  ingress_with_cidr_blocks = [
    {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      description = "HTTPS web traffic"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      description = "HTTP web traffic"
      cidr_blocks = "0.0.0.0/0"
    }
  ]
  egress_with_cidr_blocks = [
    {
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      description = "User-service ports (ipv4)"
      cidr_blocks = "0.0.0.0/0"
    },
  ]
}



#resource "aws_acm_certificate" "qa_autheo_cert" {
#  domain_name       = "qautheo.com"
#  validation_method = "DNS"
#
#  options {
#    certificate_transparency_logging_preference = "ENABLED"
#    export                                      = "ENABLED"
#  }

#}

