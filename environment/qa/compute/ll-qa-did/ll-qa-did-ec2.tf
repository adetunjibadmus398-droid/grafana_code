module "ec2_instance" {
  source = "git::ssh://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//ec2?ref=ec2-v0.1.0"

  name = "ll-qa-did-web"

  instance_type          = "t3.large"
  key_name               = "qa-key"
  subnet_id              = "subnet-08a0a9f626dbd7b4c"
  vpc_security_group_ids = [module.did_ec2_sg.security_group_id]
  ami                    = "ami-05ffe3c48a9991133"

  iam_role_use_name_prefix = false

  iam_role_name = "ll-qa-did-web-role"

  root_block_device = {
    size = 100
  }

  create_security_group = false

  tags = {
    Name        = "ll-qa-did"
    Environment = "qa"
    App         = "Did"
    Project     = "Did"
    ManagedBy   = "Terraform"
    CostCenter  = "QA001"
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
              aws s3 cp s3://qa-operations-ll/scripts/user-data/did_web_user_data.sh .
              chmod +x did_web_user_data.sh
              ./did_web_user_data.sh
              # Your installation and configuration commands here
              EOF
}

resource "aws_iam_policy" "custom" {
  name        = "ll-qa-did-s3-read-policy"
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
          "arn:aws:s3:::qa-operations-ll",
          "arn:aws:s3:::qa-operations-ll/*"
        ]
      }
    ]
  })
}





module "did_ec2_sg" {
  source = "git::ssh://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//security_group?ref=security_group-v0.1.0"

  name            = "ll-qa-did-web-sg"
  description     = "Security group for ll-qa-did-web- instance"
  vpc_id          = "vpc-0115160920b34e91b"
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
      from_port   = 5002
      to_port     = 5002
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 9090
      to_port     = 9090
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 8002
      to_port     = 8002
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 13001
      to_port     = 13001
      protocol    = "tcp"
      description = "Allow web access VPN"
      cidr_blocks = "10.12.0.0/22"
    },
    {
      from_port   = 9092
      to_port     = 9092
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 3004
      to_port     = 3004
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 0
      to_port     = 65535
      protocol    = "tcp"
      description = "Allow all ports for Windows Jumpbox"
      cidr_blocks = "10.10.101.52/32"
    },
    {
      from_port   = 9091
      to_port     = 9091
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 30083 
      to_port     = 30083
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    }
  ]

  ingress_with_source_security_group_id = [
    {
      from_port                = 80
      to_port                  = 80
      protocol                 = "tcp"
      description              = "Allow http access from ALB"
      source_security_group_id = module.did_alb_sg.security_group_id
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