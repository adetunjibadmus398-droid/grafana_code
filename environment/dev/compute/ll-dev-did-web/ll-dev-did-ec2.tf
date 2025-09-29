module "ec2_instance" {
  source = "git::ssh://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//ec2?ref=ec2-v0.1.0"

  name = "ll-dev-did-web02"

  instance_type          = "t3.large"
  key_name               = "dev-key"
  subnet_id              = "subnet-09bd3c3e0753dbfbb"
  vpc_security_group_ids = [module.did_ec2_sg.security_group_id]
  ami                    = "ami-04eecdb0ce7adc7b9"

  iam_role_use_name_prefix = null

  iam_instance_profile = "ll-dev-did-web-profile"

  root_block_device = {
    size = 100
  }

  create_security_group = false

  tags = {
    Name        = "ll-dev-did"
    Environment = "dev"
    App         = "Did"
    Project     = "Did"
    ManagedBy   = "Terraform"
    CostCenter  = "DEV001"
  }

  create_iam_instance_profile = false

  user_data = <<-EOF
              #!/bin/bash
              cd /root
              aws s3 cp s3://dev-operations-ll/scripts/user-data/did_web_user_data.sh .
              chmod +x did_web_user_data.sh
              ./did_web_user_data.sh
              # Your installation and configuration commands here
              EOF
}





module "did_ec2_sg" {
  source = "git::ssh://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//security_group?ref=security_group-v0.1.0"

  name            = "ll-dev-did-web02-sg"
  description     = "Security group for ll-dev-did-web- instance"
  vpc_id          = "vpc-04c90232f7a7dacdb"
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
      from_port   = 6005
      to_port     = 6005
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 5001
      to_port     = 5001
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 4001
      to_port     = 4001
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
      from_port   = 9090
      to_port     = 9090
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 18001
      to_port     = 18001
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
      description = "Allow Web access VPN"
      cidr_blocks = "10.12.0.0/22"
    },
    {
      from_port   = 61871
      to_port     = 61871
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 30084
      to_port     = 30084
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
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
    },
    {
      from_port   = 8080
      to_port     = 8080
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 3000
      to_port     = 3000
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 6001
      to_port     = 6001
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
  ]

  ingress_with_source_security_group_id = [
    {
      from_port                = 0
      to_port                  = 65535
      protocol                 = "tcp"
      description              = "Allow all ports for windows jumpbox"
      source_security_group_id = "sg-099da97a48af334e6"
    },
    {
      from_port                = 22
      to_port                  = 22
      protocol                 = "tcp"
      description              = "Allow ssh from SG"
      source_security_group_id = "sg-0a42b409d33f49850"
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