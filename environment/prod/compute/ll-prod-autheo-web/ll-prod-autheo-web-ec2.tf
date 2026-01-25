# First EC2 Instance (AZ1) - Your existing instance
module "ec2_instance_az1" {
  source = "C:/repos/autheo-network/launchlegends-aws-terraform-modules/ec2?ref=ec2-v0.1.0"

  name = "ll-prod-autheo-web-az1"

  instance_type          = "t3.large"
  key_name               = "prod-key"
  subnet_id              = "subnet-0899f6fb4cc0cefdc"  # AZ1
  vpc_security_group_ids = [module.autheo_ec2_sg.security_group_id]
  ami                    = "ami-07ff62358b87c7116"

  iam_role_use_name_prefix = false
  iam_role_name            = "ll-prod-autheo-web-role"

  root_block_device = {
    size = 100
  }

  create_security_group = false

  tags = {
    Name        = "ll-prod-autheo-web-az1"
    Environment = "prod"
    OS          = "AmazonLinux"
    App         = "Autheo"
    Project     = "Autheo"
    ManagedBy   = "Terraform"
    CostCenter  = "PROD001"
  }

  create_iam_instance_profile = true
  iam_role_description        = "IAM role for EC2 instance"
  iam_role_policies = {
    AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
    CustomS3Policy               = aws_iam_policy.custom.arn
  }

  user_data = <<-EOF
              #!/bin/bash
              cd /root
              aws s3 cp s3://prod-operations-ll/scripts/user-data/authero_web_user_data.sh .
              chmod +x authero_web_user_data.sh
              ./authero_web_user_data.sh
              # Your installation and configuration commands here
              yum install -y nginx
              aws s3 cp s3://prod-operations-ll/scripts/autheoweb/restart_app.sh /usr/share/nginx
              chmod 744 /usr/share/nginx/restart_app.sh
              EOF
}

# Second EC2 Instance (AZ2) - New instance for redundancy
module "ec2_instance_az2" {
  source = "C:/repos/autheo-network/launchlegends-aws-terraform-modules/ec2?ref=ec2-v0.1.0"

  name = "ll-prod-autheo-web-az2"

  instance_type          = "t3.large"
  key_name               = "prod-key"
  subnet_id              = "subnet-052ee447412e34200"  # AZ2 - Different subnet
  vpc_security_group_ids = [module.autheo_ec2_sg.security_group_id]  # Reuse same SG
  ami                    = "ami-07ff62358b87c7116"

  # Reuse IAM role from first instance
  iam_role_use_name_prefix    = false
  iam_role_name               = "ll-prod-autheo-web-role"
  create_iam_instance_profile = false  # Don't create new profile
  iam_instance_profile        = module.ec2_instance_az1.iam_instance_profile_id  # Use existing

  root_block_device = {
    size = 100
  }

  create_security_group = false  # Reuse existing SG

  tags = {
    Name        = "ll-prod-autheo-web-az2"
    Environment = "prod"
    OS          = "AmazonLinux"
    App         = "Autheo"
    Project     = "Autheo"
    ManagedBy   = "Terraform"
    CostCenter  = "PROD001"
  }

  user_data = <<-EOF
              #!/bin/bash
              cd /root
              aws s3 cp s3://prod-operations-ll/scripts/user-data/authero_web_user_data.sh .
              chmod +x authero_web_user_data.sh
              ./authero_web_user_data.sh
              # Your installation and configuration commands here
              yum install -y nginx
              aws s3 cp s3://prod-operations-ll/scripts/autheoweb/restart_app.sh /usr/share/nginx
              chmod 744 /usr/share/nginx/restart_app.sh
              EOF
}

# Shared IAM Policy (used by both instances)
resource "aws_iam_policy" "custom" {
  name        = "ll-prod-autheo-s3-read-policy"
  description = "A custom policy for specific S3 access"

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "s3:GetObject",
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ],
        Resource = [
          "arn:aws:s3:::prod-operations-ll",
          "arn:aws:s3:::prod-operations-ll/*"
        ]
      }
    ]
  })
}

# Shared Security Group (used by both instances)
module "autheo_ec2_sg" {
  source = "C:/repos/autheo-network/launchlegends-aws-terraform-modules/security_group?ref=security_group-v0.1.0"

  name            = "ll-prod-autheo-website-sg"
  description     = "Security group for ll-prod-autheo-web instances"
  vpc_id          = "vpc-0eb0dc393870a214a"
  use_name_prefix = false

  ingress_with_cidr_blocks = [
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      description = "Allow SSH access from jenkins server"
      cidr_blocks = "10.10.1.234/32"
    },
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      description = "Allow SSH access from jenkins server"
      cidr_blocks = "10.10.101.52/32"
    }
  ]

  ingress_with_source_security_group_id = [
    {
      from_port                = 80
      to_port                  = 80
      protocol                 = "tcp"
      description              = "Allow http access from ALB"
      source_security_group_id = module.autheo_alb_sg.security_group_id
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
