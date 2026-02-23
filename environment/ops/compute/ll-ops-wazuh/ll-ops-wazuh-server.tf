# This Terraform configuration creates an Amazon Linux 2023 EC2 instance
# for a Wazuh server, its associated security group, and IAM role.

# --- AWS Provider Configuration ---
provider "aws" {
  region = var.aws_region
}

# --- IAM Role for Wazuh Server ---
# This IAM role will be assumed by the EC2 instance.
resource "aws_iam_role" "wazuh_server_role" {
  name = "ll-ops-wazuh-server-ec2-role"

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
    Project     = "Wazuh"
    ManagedBy   = "Terraform"
  }
}

# --- Attach AmazonSSMManagedInstanceCore Policy ---
# This managed policy grants the necessary permissions for the EC2 instance
# to be managed by AWS Systems Manager (SSM).
resource "aws_iam_role_policy_attachment" "wazuh_server_ssm_policy_attachment" {
  role       = aws_iam_role.wazuh_server_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# --- IAM Policy for Ops S3 Bucket Read Access ---
# This policy allows read-only access to the 'ops-operations-ll' S3 bucket.
resource "aws_iam_policy" "wazuh_server_ops_s3_read_policy" {
  name        = "ll-ops-wazuh-server-s3-read-policy"
  description = "Allows read-only access to the ops-operations-ll S3 bucket for the Wazuh server."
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
    Project     = "Wazuh"
    ManagedBy   = "Terraform"
  }
}

# --- Attach Ops S3 Read Policy to Wazuh Server Role ---
resource "aws_iam_role_policy_attachment" "wazuh_server_ops_s3_read_policy_attachment" {
  role       = aws_iam_role.wazuh_server_role.name
  policy_arn = aws_iam_policy.wazuh_server_ops_s3_read_policy.arn
}

# --- IAM Instance Profile for Wazuh Server ---
# An instance profile is a container for an IAM role that you can use to pass
# the role information to an EC2 instance.
resource "aws_iam_instance_profile" "wazuh_server_profile" {
  name = "ll-ops-wazuh-server-ec2-profile"
  role = aws_iam_role.wazuh_server_role.name

  tags = {
    Environment = "ops"
    Project     = "Wazuh"
    ManagedBy   = "Terraform"
  }
}

# --- Security Group for Wazuh Server ---
# Allows inbound traffic on required Wazuh ports from the internal network (10.10.0.0/24).
resource "aws_security_group" "wazuh_server_sg" {
  name        = "ll-ops-wazuh-server-sg"
  description = "Security group for Wazuh Server"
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
  ingress {
    from_port   = 514
    to_port     = 514
    protocol    = "udp"
    cidr_blocks = [var.allowed_internal_cidr]
    description = "Syslog (UDP)"
  }

  # Ingress: Wazuh API / Agent Enrollment (often same port)
  ingress {
    from_port   = 55000
    to_port     = 55000
    protocol    = "tcp"
    cidr_blocks = [var.allowed_internal_cidr]
    description = "Wazuh API / Agent Enrollment"
  }

  # Ingress: OpenSearch/Indexer (if co-located)
  ingress {
    from_port   = 9200
    to_port     = 9200
    protocol    = "tcp"
    cidr_blocks = [var.allowed_internal_cidr]
    description = "OpenSearch/Indexer HTTP"
  }
  ingress {
    from_port   = 9300
    to_port     = 9300
    protocol    = "tcp"
    cidr_blocks = [var.allowed_internal_cidr]
    description = "OpenSearch/Indexer Transport"
  }

  # Ingress: Wazuh Dashboard/Kibana (if co-located)
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.allowed_internal_cidr]
    description = "Wazuh Dashboard HTTPS"
  }
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.allowed_internal_cidr]
    description = "Wazuh Dashboard HTTP (if not using HTTPS)"
  }

  # Ingress: SSH for management (optional, consider SSM Session Manager instead)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_internal_cidr] # Allow SSH from internal network
    description = "SSH from internal network"
  }
 # Ingress: Wazuh Dashboard/Kibana (if co-located)
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["10.12.0.0/16"]
    description = "Wazuh Dashboard HTTPS"
  }
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["10.12.0.0/16"]
    description = "Wazuh Dashboard HTTP (if not using HTTPS)"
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
    Name        = "ll-ops-wazuh-server-sg"
    Environment = "ops"
    Project     = "Wazuh"
    ManagedBy   = "Terraform"
  }
}

# --- Wazuh Server EC2 Instance ---
resource "aws_instance" "wazuh_server" {
  ami                         = "ami-0b4bf073b81ce6c68" # Updated AMI ID directly Wazuh All In One
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id # Place in a private subnet
  vpc_security_group_ids      = [aws_security_group.wazuh_server_sg.id]
  associate_public_ip_address = false # Typically in a private subnet, accessed via Jumpbox/VPN
  key_name                    = "ops-key"
  iam_instance_profile = aws_iam_instance_profile.wazuh_server_profile.name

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
              hostnamectl set-hostname ll-ops-wazuh-server
              echo "127.0.0.1 ll-ops-wazuh-server" >> /etc/hosts
              sudo yum install -y https://s3.amazonaws.com/ec2-downloads-windows/SSMAgent/latest/linux_amd64/amazon-ssm-agent.rpm
              sudo systemctl status amazon-ssm-agent
              sudo systemctl start amazon-ssm-agent
              setenforce 0
              sudo sed -i -e "s/^SELINUX=.*/SELINUX=disabled/" /etc/selinux/config
              aws s3 cp s3://ops-operations-ll/scripts/user-data/wazuh_server_user_data.sh .
              chmod +x wazuh_server_user_data.sh 
              ./wazuh_server_user_data.sh
              EOF

  tags = {
    Name        = "ll-ops-wazuh-server"
    Environment = "ops"
    Project     = "Wazuh"
    ManagedBy   = "Terraform"
    PlatformType = "Linux"
    vpc_id       = "vpc-04c90232f7a7dacdb"
  }
}

# --- Outputs ---
output "wazuh_server_id" {
  description = "The ID of the Wazuh Server EC2 instance."
  value       = aws_instance.wazuh_server.id
}

output "wazuh_server_private_ip" {
  description = "The Private IP address of the Wazuh Server EC2 instance."
  value       = aws_instance.wazuh_server.private_ip
}
