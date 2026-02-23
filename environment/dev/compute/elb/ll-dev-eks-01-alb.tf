data "aws_vpc" "existing" {
  id = "vpc-04c90232f7a7dacdb"
}

data "aws_subnets" "public" {
  filter {
    name   = "subnet-id"
    values = ["subnet-04d22f1eac26d66c4", "subnet-0a4297e98bb1bbc4d"]
  }
}

module "alb" {
  source  = "terraform-aws-modules/alb/aws"
   version = "9.17.0"

  name               = "ll-dev-eks-01-alb"
  load_balancer_type = "application"
  vpc_id             = data.aws_vpc.existing.id
  subnets            = data.aws_subnets.public.ids
  internal           = false

  security_group_ingress_rules = {
    http_80_tcp = {
      from_port = 80
      to_port   = 80
      protocol  = "tcp"
      cidr_ipv4 = "0.0.0.0/0"
    }
    http_8080_tcp = {
      from_port = 8080
      to_port   = 8080
      protocol  = "tcp"
      cidr_ipv4 = "0.0.0.0/0"
    }
  }

  target_groups = {
    kubernetes-dashboard = {
      name_prefix      = "deveks"
      backend_protocol = "HTTPS"
      backend_port     = var.target_group_port
      target_type      = "ip"
      target_id        = "i-030305fe6f5cb88aa"
      health_check = {
        enabled             = true
        protocol            = "HTTPS"
        path                = var.health_check_path
        healthy_threshold   = 2
        unhealthy_threshold = 2
        timeout             = 5
        interval            = 10
        matcher             = "200"
      }
      
    }
  }

  listeners = {
    http_80_forward = {
      port     = 80
      protocol = "HTTP"
      forward = {
        target_group_key = "kubernetes-dashboard"
      }
    }

    http_8080_forward = {
      port     = 8080
      protocol = "HTTP"
      forward = {
        target_group_key = "kubernetes-dashboard"
      }
    }
  }

  tags = {
    Name        = "ll-dev-eks-01-alb"
    Environment = "dev"
  }
}

resource "aws_security_group_rule" "allow_alb_to_eks" {
  type                     = "ingress"
  from_port                = var.target_group_port
  to_port                  = var.target_group_port
  protocol                 = "tcp"
  source_security_group_id = module.alb.security_group_id
  security_group_id        = "sg-0f87266d18a41efa3" # EKS worker node SG
  description              = "Allow ALB traffic to EKS workers for kubernetes-dashboard"
}

