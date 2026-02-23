# environments/dev/compute/ll-dev-did-web-ec2.tf
# This file defines the EC2 instance, its associated IAM role, and security groups
# for the 'dev' environment.

locals {
  volume_type = "gp3"
  volume_size = "100"
}
# --- IAM Role for EC2 Instance ---
# This IAM role will be assumed by the EC2 instance. It grants permissions
# necessary for the instance to interact with other AWS services securely.



resource "aws_iam_role" "did_web_role" {
  name = "ll-dev-did-web-role"
  lifecycle {
    prevent_destroy = true
    ignore_changes  = all
  }
  # The 'assume_role_policy' defines who can assume this role.
  # In this case, it's allowing the EC2 service to assume the role.
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      },
    ]
  })

  tags = {
    Environment = var.env
    Project     = "DID"
  }
}

# --- Attach AmazonSSMManagedInstanceCore Policy ---
# This managed policy grants the necessary permissions for the EC2 instance
# to be managed by AWS Systems Manager (SSM), allowing you to connect via Session Manager.
resource "aws_iam_role_policy_attachment" "did_web_ssm_policy_attachment" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  role       = aws_iam_role.did_web_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# --- Inline Policy for S3 Read Access ---
# This inline policy grants read-only access to the S3 bucket where your
# software and scripts are stored. This is crucial for the EC2 instance
# to fetch necessary files during bootstrapping or operation.
resource "aws_iam_policy" "did_s3_read_policy" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  name = "ll-dev-did-s3-read-policy"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "s3:GetObject",
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ]
        Effect = "Allow"
        #   # Updated: Hardcoded S3 Bucket ARN
        Resource = [
          "arn:aws:s3:::dev-operations-ll",
          "arn:aws:s3:::dev-operations-ll/*"
        ]
      },
    ]
  })
}

resource "aws_iam_role_policy_attachment" "did_web_s3_policy_attachment" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  role       = aws_iam_role.did_web_role.name
  policy_arn = aws_iam_policy.did_s3_read_policy.arn
}

# --- EC2 Instance Profile ---
# An instance profile is a container for an IAM role that you can use to pass
# the role information to an EC2 instance.
resource "aws_iam_instance_profile" "did_web_profile" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  name = "ll-dev-did-web-profile"
  role = aws_iam_role.did_web_role.name

  tags = {
    Environment = var.env
    Project     = "DID"
  }
}

module "did_web_sg" {


  source = "../../../../modules/security-group"

  name        = "${var.did_web_instance_name}-sg"
  description = "Security group for the ${var.did_web_instance_name} instance"
  vpc_id      = "vpc-04c90232f7a7dacdb" # Reference output from the vpc module
  # Ingress rule to allow SSH from a specific IP
  ingress_with_cidr_blocks = [
    {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      description = "Allow web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 8002
      to_port     = 8002
      protocol    = "tcp"
      description = "Allow web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 9090
      to_port     = 9090
      protocol    = "tcp"
      description = "Allow web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 9091
      to_port     = 9091
      protocol    = "tcp"
      description = "Allow web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 9092
      to_port     = 9092
      protocol    = "tcp"
      description = "Allow web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 30084
      to_port     = 30084
      protocol    = "tcp"
      description = "Allow web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 30083
      to_port     = 30083
      protocol    = "tcp"
      description = "Allow web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 5002
      to_port     = 5002
      protocol    = "tcp"
      description = "Allow web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 0
      to_port     = 65535
      protocol    = "tcp"
      description = "Allow all ports for VPN"
      cidr_blocks = "10.12.0.0/22"
    }
  ]
  # Ingress rule to allow SSH from another SG
  ingress_with_source_security_group_id = [
    {
      from_port                = 22
      to_port                  = 22
      protocol                 = "tcp"
      description              = "Allow SSH from SG"
      source_security_group_id = "sg-0a42b409d33f49850"
    },
    {
      from_port                = 0
      to_port                  = 65535
      protocol                 = "tcp"
      description              = "Allow all ports for Windows Jumpbox"
      source_security_group_id = "sg-099da97a48af334e6"
    }
  ]
  # Egress rule to allow all outbound traffic
  egress_with_cidr_blocks = [
    {
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_blocks = "0.0.0.0/0"
    }
  ]

  tags = {
    Name        = "ll-dev-did-web-sg"
    Environment = "dev"
  }
}




# Create the EC2 instance using our reusable module
module "did_web_instance" {
  source = "../../../../modules/ec2"

  #name         = var.did_instance_name
  name          = var.did_web_instance_name
  instance_type = var.instance_type
  key_name      = var.key_name
  ami_id        = var.ami_id

  root_block_device = [{
    volume_size           = 100
    volume_type           = local.volume_type
    encrypted             = true
    delete_on_termination = true # Optional: Set to true to delete the volume when the instance is terminated
  }]
  # Launch the instance into the first public subnet created by the VPC module
  #subnet_id = module.vpc.public_subnets[0]
  subnet_id = "subnet-0a4297e98bb1bbc4d"
  # Attach the security group we just created
  vpc_security_group_ids = [module.did_web_sg.security_group_id]

  # Attach the pre-existing IAM role
  # iam_instance_profile_name = var.iam_instance_profile_name
  iam_instance_profile_name = "ll-dev-did-web-profile"

  tags = {
    Name        = var.did_web_instance_name
    Environment = var.env
    App         = "DID"
    Project     = "DID"
    ManagedBy   = "Terraform"
    CostCenter  = "DEV001"
    PlatformType = "Linux"
    vpc_id       = "vpc-04c90232f7a7dacdb"
  }
  user_data = <<-EOF
              #!/bin/bash
              cd /root
              aws s3 cp s3://dev-operations-ll/scripts/user-data/did_web_user_data.sh .
              chmod +x did_web_user_data.sh
              ./did_web_user_data.sh
              # Your installation and configuration commands here
              EOF

}



#Create EIP
resource "aws_eip" "DID_Web_EIP" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  domain     = "vpc"
  instance   = module.did_web_instance.id
  depends_on = [module.did_web_instance]
  tags = {
    Name        = "dev_did_web_eip"
    Environment = var.env
    App         = "DID"
    Project     = "DID"
    ManagedBy   = "Terraform"
    CostCenter  = "DEV001"
  }
}

# Create the EC2 instance using our reusable module
module "did_test_instance" {
  source = "../../../../modules/ec2"

  #name         = var.did_instance_name
  name          = var.did_test_instance_name
  instance_type = var.instance_type
  key_name      = var.key_name
  ami_id        = var.ami_id

  root_block_device = [{
    volume_size           = 100
    volume_type           = local.volume_type
    encrypted             = true
    delete_on_termination = true # Optional: Set to true to delete the volume when the instance is terminated
  }]
  # Launch the instance into the first public subnet created by the VPC module
  #subnet_id = module.vpc.public_subnets[0]
  subnet_id = "subnet-04d22f1eac26d66c4"
  # Attach the security group we just created
  vpc_security_group_ids = [module.did_web_sg.security_group_id]

  # Attach the pre-existing IAM role
  # iam_instance_profile_name = var.iam_instance_profile_name
  iam_instance_profile_name = "ll-dev-did-web-profile"

  tags = {
    Name        = var.did_test_instance_name
    Environment = var.env
    App         = "DID"
    Project     = "DID"
    ManagedBy   = "Terraform"
    CostCenter  = "DEV001"
    PlatformType = "Linux"
    vpc_id       = "vpc-04c90232f7a7dacdb"
  }
  user_data = <<-EOF
              #!/bin/bash
              cd /root
              aws s3 cp s3://dev-operations-ll/scripts/user-data/did_web_user_data.sh .
              chmod +x did_web_user_data.sh
              ./did_web_user_data.sh
              # Your installation and configuration commands here
              EOF

}



#Create EIP
resource "aws_eip" "DID_Test_EIP" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  domain     = "vpc"
  instance   = module.did_test_instance.id
  depends_on = [module.did_test_instance]
  tags = {
    Name        = "dev_did_test_eip"
    Environment = var.env
    App         = "DID"
    Project     = "DID"
    ManagedBy   = "Terraform"
    CostCenter  = "DEV001"
  }
}