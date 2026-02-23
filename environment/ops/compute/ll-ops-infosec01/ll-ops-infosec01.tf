# This Terraform configuration creates an Amazon Linux 2023 EC2 instance
# for a InfoSec01 server, its associated security group, and IAM role.

# --- AWS Provider Configuration ---
provider "aws" {
  region = var.aws_region
}

# --- IAM Role for InfoSec01 Server ---
# This IAM role will be assumed by the EC2 instance.
resource "aws_iam_role" "infosec01_role" {
  name = "ll-ops-infosec01-ec2-role"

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
    Environment = "ops"
    Project     = "InfoSec"
    ManagedBy   = "Terraform"
  }
}

# --- Attach AmazonSSMManagedInstanceCore Policy ---
# This managed policy grants the necessary permissions for the EC2 instance
# to be managed by AWS Systems Manager (SSM).
resource "aws_iam_role_policy_attachment" "infosec01_ssm_policy_attachment" {
  role       = aws_iam_role.infosec01_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# --- IAM Policy for Ops S3 Bucket Read Access ---
# This policy allows read-only access to the 'ops-operations-ll' S3 bucket.
resource "aws_iam_policy" "infosec01_ops_s3_read_policy" {
  name        = "ll-ops-infosec01-s3-read-policy"
  description = "Allows read-only access to the ops-operations-ll S3 bucket for the InfoSec01 server."
  policy      = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ]
        Resource = [
          "arn:aws:s3:::ops-operations-ll", # Changed bucket name to ops-operations-ll
          "arn:aws:s3:::ops-operations-ll/*" # Changed bucket name to ops-operations-ll
        ]
      }
    ]
  })

  tags = {
    Environment = "ops"
    Project     = "InfoSec"
    ManagedBy   = "Terraform"
  }
}

# --- Attach Ops S3 Read Policy to InfoSec Server Role ---
resource "aws_iam_role_policy_attachment" "infosec01_ops_s3_read_policy_attachment" {
  role       = aws_iam_role.infosec01_role.name
  policy_arn = aws_iam_policy.infosec01_ops_s3_read_policy.arn
}

# --- IAM Instance Profile for InfoSec Server ---
# An instance profile is a container for an IAM role that you can use to pass
# the role information to an EC2 instance.
resource "aws_iam_instance_profile" "infosec01_profile" {
  name = "ll-ops-infosec01-ec2-profile"
  role = aws_iam_role.infosec01_role.name

  tags = {
    Environment = "ops"
    Project     = "InfoSec"
    ManagedBy   = "Terraform"
  }
}

# --- Security Group for InfoSec Server ---
# Allows inbound traffic on required InfoSec ports from the internal network (10.10.0.0/24).
resource "aws_security_group" "infosec01_sg" {
  name        = "ll-ops-infosec01-sg"
  description = "Security group for InfoSec Server"
  vpc_id      = var.vpc_id

  # Ingress: Wazuh Manager (Agent communication)
  ingress {
    from_port   = 1514
    to_port     = 1515
    protocol    = "tcp"
    cidr_blocks = [var.allowed_internal_cidr]
    description = "Wazuh Agent to Manager (TCP)"
  }
  ingress {
    from_port   = 1514
    to_port     = 1515
    protocol    = "udp"
    cidr_blocks = [var.allowed_internal_cidr]
    description = "Wazuh Agent to Manager (UDP - for older agents/syslog)"
  }



  # Ingress: SSH for management (optional, consider SSM Session Manager instead)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_internal_cidr] # Allow SSH from internal network
    description = "SSH from internal network"
  }
  # Ingress: SSH for management (optional, consider SSM Session Manager instead)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["10.12.0.0/16"] # Allow SSH from internal network
    description = "SSH from internal network"
  }



  # Egress: Allow all outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1" # All protocols
    cidr_blocks = ["0.0.0.0/0"] # Allow all outbound traffic
    description = "Allow all outbound traffic"
  }

  tags = {
    Name        = "ll-ops-infosec01-sg"
    Environment = "ops"
    Project     = "InfoSec"
    ManagedBy   = "Terraform"
  }
}

# --- InfoSec Server EC2 Instance ---
resource "aws_instance" "infosec01" {
  ami                         = "ami-0dd239e274077553a" # Updated AMI ID directly InfoSec 
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id # Place in a private subnet
  vpc_security_group_ids      = [aws_security_group.infosec01_sg.id]
  associate_public_ip_address = false # Typically in a private subnet, accessed via Jumpbox/VPN
  key_name                    = "ops-key"
  iam_instance_profile = aws_iam_instance_profile.infosec01_profile.name

  # Configure the root block device for 100GB and encryption
  root_block_device {
    volume_size           = 100
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  # User data to change hostname
  user_data = <<-EOF
              #!/bin/bash
              hostnamectl set-hostname ll-ops-infosec01
              echo "127.0.0.1 ll-ops-infosec01" >> /etc/hosts
              sudo yum install -y https://s3.amazonaws.com/ec2-downloads-windows/SSMAgent/latest/linux_amd64/amazon-ssm-agent.rpm
              sudo systemctl status amazon-ssm-agent
              sudo systemctl start amazon-ssm-agent
              setenforce 0
              sudo sed -i -e "s/^SELINUX=.*/SELINUX=disabled/" /etc/selinux/config
              aws s3 cp s3://ops-operations-ll/scripts/user-data/infosec01_user_data.sh .
              chmod +x infosec01_user_data.sh 
              ./infosec01_user_data.sh
              EOF

  tags = {
    Name        = "ll-ops-infosec01"
    Environment = "ops"
    Project     = "InfoSec"
    ManagedBy   = "Terraform"
    PlatformType = "Linux"
    vpc_id       = "vpc-04c90232f7a7dacdb"
  }
}

# --- Outputs ---
output "infosec01_id" {
  description = "The ID of the InfoSec Server EC2 instance."
  value       = aws_instance.infosec01.id
}

output "infosec01_private_ip" {
  description = "The Private IP address of the InfoSec Server EC2 instance."
  value       = aws_instance.infosec01.private_ip
}
