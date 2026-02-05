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
      certificate_arn = "arn:aws:acm:us-east-1:134857759015:certificate/dee6ea4d-baf5-4670-bc7f-0057b943a72a"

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
      target_id   = module.ec2_instance_az1.id  # Keep this - ALB module handles first instance

      # Enhanced health check
      health_check = {
        enabled             = true
        interval            = 30
        path                = "/"
        port                = "traffic-port"
        healthy_threshold   = 2
        unhealthy_threshold = 3
        timeout             = 10
        protocol            = "HTTP"
        matcher             = "200-399"
      }

      # Stickiness
      stickiness = {
        enabled         = true
        cookie_duration = 86400
        type            = "lb_cookie"
      }

      deregistration_delay = 30
    }
  }

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
    Project     = "Autheo"
    Name        = "ll-prod-autheo-web-alb"
  }
}

# Register SECOND instance (AZ2) with target group
# First instance (AZ1) is registered by the module via target_id above
resource "aws_lb_target_group_attachment" "az2" {
  target_group_arn = module.alb.target_groups["ex-instance"].arn
  target_id        = module.ec2_instance_az2.id
  port             = 80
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
