module "alb" {
  source = "git::ssh://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//alb?ref=alb-v0.1.0"

  name    = "ll-qa-did-web-alb"
  vpc_id  = data.aws_vpc.existing.id
  subnets = data.aws_subnets.public.ids

  create_security_group = false

  security_groups = [module.did_alb_sg.security_group_id]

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
      certificate_arn = aws_acm_certificate.qa_did_cert.arn

      forward = {
        target_group_key = "ex-instance"
      }
    }
    ex-http = {
      port            = 8085
      protocol        = "HTTP"
      forward = {
        target_group_key = "ex-instance"
      }
    }
  }

  target_groups = {
    ex-instance = {
      name        = "ll-qa-did-tg"
      protocol    = "HTTP"
      port        = 8002
      target_type = "instance"
      target_id   = module.ec2_instance.id
    }
  }

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
    Project     = "Did"
    Name        = "ll-qa-did-alb"
  }
}



module "did_alb_sg" {
  source = "git::ssh://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//security_group?ref=security_group-v0.1.0"

  name            = "ll-qa-did-alb-sg"
  description     = "Security group for ll-qa-did-ALB"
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
    },
    {
      from_port   = 8002
      to_port     = 8002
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



resource "aws_acm_certificate" "qa_did_cert" {
  domain_name       = "didqa.autheo.com"
  validation_method = "DNS"

  options {
    certificate_transparency_logging_preference = "ENABLED"
  }

}

