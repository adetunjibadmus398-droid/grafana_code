provider "aws" {
  region = var.aws_region
}

locals {
  volume_type = "gp3"
  volume_size = "500"
}
# --- IAM Role for EC2 Instance ---
# This IAM role will be assumed by the EC2 instance. It grants permissions
# necessary for the instance to interact with other AWS services securely.



resource "aws_iam_role" "autheo_test_net_role" {
  name = "ll-dev-autheo-test-net-role"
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
    Project     = "Autheo"
  }
}

# --- Attach AmazonSSMManagedInstanceCore Policy ---
# This managed policy grants the necessary permissions for the EC2 instance
# to be managed by AWS Systems Manager (SSM), allowing you to connect via Session Manager.
resource "aws_iam_role_policy_attachment" "autheo_test_net_ssm_policy_attachment" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  role       = aws_iam_role.autheo_test_net_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# --- Inline Policy for S3 Read Access ---
# This inline policy grants read-only access to the S3 bucket where your
# software and scripts are stored. This is crucial for the EC2 instance
# to fetch necessary files during bootstrapping or operation.
resource "aws_iam_policy" "autheo_test_net_s3_read_policy" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  name = "ll-autheo-test--s3-read-policy"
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

resource "aws_iam_role_policy_attachment" "autheo_test_net_s3_policy_attachment" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  role       = aws_iam_role.autheo_test_net_role.name
  policy_arn = aws_iam_policy.autheo_test_net_s3_read_policy.arn
}

# --- EC2 Instance Profile ---
# An instance profile is a container for an IAM role that you can use to pass
# the role information to an EC2 instance.
resource "aws_iam_instance_profile" "autheo_test_net_profile" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  name = "ll-dev-autheo-test-net-profile"
  role = aws_iam_role.autheo_test_net_role.name

  tags = {
    Environment = var.env
    Project     = "Autheo"
  }
}

module "autheo_test_net_sg" {


  source = "../../../../modules/security-group"

  name        = "${var.autheo_test_net_instance_name}-sg"
  description = "Security group for the ${var.autheo_test_net_instance_name} instance"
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
      from_port   = 3000
      to_port     = 3000
      protocol    = "tcp"
      description = "Allow web access"
      cidr_blocks = "0.0.0.0/0"
    },
        {
      from_port   = 5001
      to_port     = 5001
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
    }
  ]
  # Ingress rule to allow SSH from another SG
  ingress_with_source_security_group_id = [
    {
      from_port                = 22
      to_port                  = 22
      protocol                 = "tcp"
      description              = "Allow SSH from Jenkins"
      source_security_group_id = "sg-0a42b409d33f49850"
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
    Name        = "ll-dev-autheo-test-net-sg"
    Environment = "dev"
  }
}




# Create the EC2 instance using our reusable module
module "autheo_test_net_instance" {
  source = "../../../../modules/ec2"

  #name         = var.did_instance_name
  name          = var.autheo_test_net_instance_name
  instance_type = var.instance_type
  key_name      = var.key_name
  ami_id        = var.ami_id

  root_block_device = [{
    volume_size           = 500
    volume_type           = local.volume_type
    encrypted             = true
    delete_on_termination = true # Optional: Set to true to delete the volume when the instance is terminated
  }]
  # Launch the instance into the first public subnet created by the VPC module
  #subnet_id = module.vpc.public_subnets[0]
  subnet_id = "subnet-09bd3c3e0753dbfbb"
  # Attach the security group we just created
  vpc_security_group_ids = [module.autheo_test_net_sg.security_group_id]

  # Attach the pre-existing IAM role
  # iam_instance_profile_name = var.iam_instance_profile_name
  iam_instance_profile_name = "ll-dev-autheo-test-net-profile"

  tags = {
    Name        = var.autheo_test_net_instance_name
    Environment = var.env
    App         = "Autheo"
    Project     = "Autheo"
    ManagedBy   = "Terraform"
    CostCenter  = "DEV001"
    PlatformType = "Linux"
    vpc_id       = "vpc-04c90232f7a7dacdb"
  }
  user_data = <<-EOF
              #!/bin/bash
              cd /root
              aws s3 cp s3://dev-operations-ll/scripts/user-data/autheo_test_net_user_data.sh .
              chmod +x autheo_test_net_user_data.sh
              ./autheo_test_net_user_data.sh
              # Your installation and configuration commands here
              EOF

}

