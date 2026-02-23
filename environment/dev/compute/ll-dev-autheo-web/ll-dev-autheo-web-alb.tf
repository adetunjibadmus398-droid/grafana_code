# --- ALB Security Group ---
# This security group allows inbound HTTPS (port 443) traffic to the ALB
# from anywhere on the internet.
resource "aws_security_group" "alb_sg" {
  name        = "ll-dev-autheo-web-alb-sg"
  description = "Allow HTTPS inbound traffic to ALB"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Allow HTTPS from anywhere
    description = "Allow HTTPS from internet"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"] # Allow all outbound traffic
  }

  tags = {
    Name        = "ll-dev-autheo-web-alb-sg"
    Environment = "dev"
    Project     = "Autheo"
    ManagedBy   = "Terraform"
  }
}

# --- Application Load Balancer (ALB) ---
resource "aws_lb" "dev_autheo_web_alb" { # Changed to dev_autheo_web_alb
  name               = "ll-dev-autheo-web-alb"
  internal           = false # Internet-facing
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]
  subnets            = var.public_subnet_ids # ALB needs to be in public subnets

  enable_deletion_protection = false # Set to true for production

  tags = {
    Name        = "ll-dev-autheo-web-alb"
    Environment = "dev"
    Project     = "Autheo"
    ManagedBy   = "Terraform"
  }
}

# --- ALB Target Group ---
# This target group defines where the ALB will forward traffic.
# It targets your Next.js EC2 instance on port 80 (HTTP).
resource "aws_lb_target_group" "dev_autheo_web_app_tg" { # Changed to dev_autheo_web_app_tg
  name     = "ll-dev-autheo-web-tg" # As requested
  port     = var.dev_autheo_web_app_port # Changed variable name
  protocol = "HTTP"                 # ALB terminates SSL, sends HTTP to instance
  vpc_id   = var.vpc_id

  health_check {
    path                = "/" # Adjust if your app has a specific health check endpoint
    protocol            = "HTTP"
    port                = var.dev_autheo_web_app_port # Changed variable name
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 3
    interval            = 30
    matcher             = "200" # Expect HTTP 200 OK
  }

  tags = {
    Name        = "ll-dev-autheo-web-tg"
    Environment = "dev"
    Project     = "Autheo"
    ManagedBy   = "Terraform"
  }
}

# --- ALB Listener (HTTPS) ---
# This listener handles incoming HTTPS traffic on port 443,
# terminates SSL using the ACM certificate, and forwards to the target group.
resource "aws_lb_listener" "https_listener" {
  load_balancer_arn = aws_lb.dev_autheo_web_alb.arn # Changed to dev_autheo_web_alb
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-2016-08" # A secure default SSL policy
  certificate_arn   = var.dev_autheo_web_acm_certificate_arn      # ARN of your issued ACM certificate

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.dev_autheo_web_app_tg.arn # Changed to dev_autheo_web_app_tg
  }

  tags = {
    Name        = "ll-dev-autheo-web-https-listener"
    Environment = "dev"
    Project     = "Autheo"
    ManagedBy   = "Terraform"
  }
}

# --- Target Group Attachment ---
# Attaches your specific EC2 instance (by private IP) to the target group.
# Note: For instances managed by Terraform, it's better to reference the instance ID directly
# e.g., target_id = aws_instance.your_dev_autheo_web_instance.id
resource "aws_lb_target_group_attachment" "dev_autheo_web_app_attachment" { # Changed to dev_autheo_web_app_attachment
  target_group_arn = aws_lb_target_group.dev_autheo_web_app_tg.arn # Changed to dev_autheo_web_app_tg
  target_id        = var.dev_autheo_web_instance_id # Changed variable name
  port             = var.dev_autheo_web_app_port            # Changed variable name
}

# --- EC2 Instance Security Group Rule ---
# This rule allows inbound HTTP (port 80) traffic to your Next.js EC2 instance
# ONLY from the ALB's security group. Replace var.dev_autheo_web_instance_sg_id with the
# actual security group ID of your Next.js EC2 instance.
resource "aws_security_group_rule" "allow_alb_to_dev_autheo_web" { # Changed to allow_alb_to_dev_autheo_web
  type              = "ingress"
  from_port         = var.dev_autheo_web_app_port # Changed variable name
  to_port           = var.dev_autheo_web_app_port # Changed variable name
  protocol          = "tcp"
  source_security_group_id = aws_security_group.alb_sg.id
  security_group_id = var.dev_autheo_web_instance_sg_id # Changed variable name
  description       = "Allow HTTP from ALB"
}

# --- Outputs ---
output "alb_dns_name" {
  description = "The DNS name of the Application Load Balancer."
  value       = aws_lb.dev_autheo_web_alb.dns_name # Changed to dev_autheo_web_alb
}

output "alb_zone_id" {
  description = "The Route 53 Hosted Zone ID of the Application Load Balancer."
  value       = aws_lb.dev_autheo_web_alb.zone_id # Changed to dev_autheo_web_alb
}