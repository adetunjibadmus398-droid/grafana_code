################################################################################
# Application Load Balancer
#
# NOTE: If you're using Istio ingress gateway (like on dev), the ALB is
# created automatically by the Istio ingress gateway service of type
# LoadBalancer. In that case, you may not need this standalone ALB.
#
# This ALB is provided for scenarios where you want:
# - A Terraform-managed ALB (not Istio-managed)
# - AWS Load Balancer Controller integration
# - Direct ALB → NodePort/target group routing
#
# TODO: Decide which approach you want:
#   Option A: Istio creates the LB (remove this file, deploy Istio)
#   Option B: Use this standalone ALB with target groups
#   Option C: Use AWS LB Controller (annotate Ingress/Service resources)
################################################################################

resource "aws_lb" "main" {
  count = var.enable_alb ? 1 : 0

  name               = "${var.cluster_name}-alb"
  internal           = var.alb_internal
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb[0].id]
  subnets            = aws_subnet.public[*].id

  enable_deletion_protection = false  # TODO: Set to true for production

  tags = {
    Name = "${var.cluster_name}-alb"
  }
}

################################################################################
# Target Group (default - route to Istio ingress or app nodeport)
################################################################################

resource "aws_lb_target_group" "default" {
  count = var.enable_alb ? 1 : 0

  name        = "${var.cluster_name}-default-tg"
  port        = 30080  # TODO: Set to your NodePort or Istio ingress port
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "instance"

  health_check {
    enabled             = true
    healthy_threshold   = 2
    unhealthy_threshold = 3
    timeout             = 5
    interval            = 30
    path                = var.alb_health_check_path
    protocol            = "HTTP"
    matcher             = "200-399"
  }

  tags = {
    Name = "${var.cluster_name}-default-tg"
  }
}

################################################################################
# Listeners
################################################################################

# HTTP → Redirect to HTTPS
resource "aws_lb_listener" "http" {
  count = var.enable_alb ? 1 : 0

  load_balancer_arn = aws_lb.main[0].arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"
    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}

# HTTPS Listener
resource "aws_lb_listener" "https" {
  count = var.enable_alb && var.certificate_arn != "" ? 1 : 0

  load_balancer_arn = aws_lb.main[0].arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.default[0].arn
  }
}

################################################################################
# TODO: Additional Target Groups
# Add target groups for specific services as needed
################################################################################

# Example: Keycloak target group
# resource "aws_lb_target_group" "keycloak" {
#   name        = "${var.cluster_name}-keycloak-tg"
#   port        = 30443
#   protocol    = "HTTP"
#   vpc_id      = aws_vpc.main.id
#   target_type = "instance"
#
#   health_check {
#     path    = "/keycloak/health"
#     matcher = "200"
#   }
# }

# Example: HTTPS listener rule for Keycloak
# resource "aws_lb_listener_rule" "keycloak" {
#   listener_arn = aws_lb_listener.https[0].arn
#   priority     = 100
#
#   action {
#     type             = "forward"
#     target_group_arn = aws_lb_target_group.keycloak.arn
#   }
#
#   condition {
#     host_header {
#       values = ["didqa.autheo.com"]
#     }
#   }
# }
