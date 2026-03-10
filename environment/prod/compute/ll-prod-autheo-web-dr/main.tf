# Autheo Web - Disaster Recovery Infrastructure
# Region: us-west-2 (Oregon)
# Purpose: Stopped standby instance for regional failover

# Provider for us-east-1 (source AMI)
provider "aws" {
  alias  = "us-east-1"
  region = "us-east-1"
}

# Provider for us-west-2 (DR region)
provider "aws" {
  alias  = "us-west-2"
  region = "us-west-2"
}

# Variables
variable "source_instance_id" {
  description = "Production instance ID to create AMI from"
  type        = string
  default     = "i-04ce1b112cd1f27d9"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dr"
}

variable "project" {
  description = "Project name"
  type        = string
  default     = "autheo-web"
}

variable "cost_center" {
  description = "Cost center for billing"
  type        = string
  default     = "engineering"
}

variable "owner" {
  description = "Infrastructure owner"
  type        = string
  default     = "devops"
}

# Local variables for naming and tagging
locals {
  name_prefix = "ll-${var.environment}-${var.project}"
  
  common_tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
    CostCenter  = var.cost_center
    Owner       = var.owner
    Purpose     = "disaster-recovery"
    Region      = "us-west-2"
  }
}

# Data source: Get source instance details
data "aws_instance" "source" {
  provider    = aws.us-east-1
  instance_id = var.source_instance_id
}

# Create AMI from source instance in us-east-1
resource "aws_ami_from_instance" "dr_ami" {
  provider           = aws.us-east-1
  name               = "${local.name_prefix}-${formatdate("YYYYMMDD-hhmmss", timestamp())}"
  source_instance_id = var.source_instance_id
  snapshot_without_reboot = true  # No downtime on production
  
  tags = merge(local.common_tags, {
    Name        = "${local.name_prefix}-ami"
    SourceRegion = "us-east-1"
  })
  
  lifecycle {
    ignore_changes = [name]  # Keep existing AMI, don't recreate on timestamp change
  }
}

# Copy AMI to us-west-2
resource "aws_ami_copy" "dr_ami_west" {
  provider          = aws.us-west-2
  name              = "${local.name_prefix}-${formatdate("YYYYMMDD-hhmmss", timestamp())}"
  source_ami_id     = aws_ami_from_instance.dr_ami.id
  source_ami_region = "us-east-1"
  
  tags = merge(local.common_tags, {
    Name         = "${local.name_prefix}-ami"
    SourceAMI    = aws_ami_from_instance.dr_ami.id
    SourceRegion = "us-east-1"
  })
  
  lifecycle {
    ignore_changes = [name]  # Keep existing AMI, don't recreate on timestamp change
  }
}

# VPC for DR (us-west-2)
resource "aws_vpc" "dr" {
  provider             = aws.us-west-2
  cidr_block           = "10.20.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
  
  tags = merge(local.common_tags, {
    Name = "dr-vpc"
  })
}

# Public Subnet
resource "aws_subnet" "dr_public" {
  provider                = aws.us-west-2
  vpc_id                  = aws_vpc.dr.id
  cidr_block              = "10.20.1.0/24"
  availability_zone       = "us-west-2a"
  map_public_ip_on_launch = true
  
  tags = merge(local.common_tags, {
    Name = "dr-vpc-subnet-public-2a"
    Type = "public"
  })
}

# Internet Gateway (Free - no NAT Gateway needed!)
resource "aws_internet_gateway" "dr" {
  provider = aws.us-west-2
  vpc_id   = aws_vpc.dr.id
  
  tags = merge(local.common_tags, {
    Name = "dr-vpc-igw"
  })
}

# Route Table for Public Subnet
resource "aws_route_table" "dr_public" {
  provider = aws.us-west-2
  vpc_id   = aws_vpc.dr.id
  
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.dr.id
  }
  
  tags = merge(local.common_tags, {
    Name = "dr-vpc-public"
  })
}

# Associate Route Table with Subnet
resource "aws_route_table_association" "dr_public" {
  provider       = aws.us-west-2
  subnet_id      = aws_subnet.dr_public.id
  route_table_id = aws_route_table.dr_public.id
}

# Security Group
resource "aws_security_group" "dr" {
  provider    = aws.us-west-2
  name        = "${local.name_prefix}-sg"
  description = "Security group for Autheo DR instance"
  vpc_id      = aws_vpc.dr.id
  
  # HTTP from anywhere
  ingress {
    description = "HTTP from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  # HTTPS from anywhere
  ingress {
    description = "HTTPS from internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  # Optional: SSH from specific IP (uncomment and set your IP)
  # ingress {
  #   description = "SSH from admin"
  #   from_port   = 22
  #   to_port     = 22
  #   protocol    = "tcp"
  #   cidr_blocks = ["YOUR_IP/32"]
  # }
  
  # Allow all outbound
  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-sg"
  })
}

# Elastic IP (persistent, free while instance is stopped)
resource "aws_eip" "dr" {
  provider = aws.us-west-2
  domain   = "vpc"
  
  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-eip"
  })
}

# IAM Role for SSM access to DR instance
resource "aws_iam_role" "dr_ssm_role" {
  provider = aws.us-west-2
  name     = "ll-dr-autheo-web-role"
  
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })
  
  tags = merge(local.common_tags, {
    Name = "ll-dr-autheo-web-role"
  })
}

# Attach AWS managed policy for SSM
resource "aws_iam_role_policy_attachment" "dr_ssm_policy" {
  provider   = aws.us-west-2
  role       = aws_iam_role.dr_ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Create instance profile
resource "aws_iam_instance_profile" "dr_profile" {
  provider = aws.us-west-2
  name     = "ll-dr-autheo-web-profile"
  role     = aws_iam_role.dr_ssm_role.name
  
  tags = merge(local.common_tags, {
    Name = "ll-dr-autheo-web-profile"
  })
}

# DR Instance
resource "aws_instance" "dr" {
  provider               = aws.us-west-2
  ami                    = aws_ami_copy.dr_ami_west.id
  instance_type          = "t3.medium"
  subnet_id              = aws_subnet.dr_public.id
  vpc_security_group_ids = [aws_security_group.dr.id]
  iam_instance_profile   = aws_iam_instance_profile.dr_profile.name
  
  # Start stopped by default
  instance_initiated_shutdown_behavior = "stop"
  
  root_block_device {
    volume_type           = "gp3"
    volume_size           = 100
    delete_on_termination = true
    encrypted             = true
    
    tags = merge(local.common_tags, {
      Name = "ll-dr-autheo-web-root-volume"
    })
  }
  
  tags = merge(local.common_tags, {
    Name          = "ll-dr-autheo-web-az1"
    AutoStart     = "false"
    BackupEnabled = "false"
  })
  
  # Lifecycle: prevent accidental deletion
  lifecycle {
    prevent_destroy = true
    ignore_changes  = [ami]  # Don't replace instance when AMI updates
  }
}

# Associate Elastic IP with instance
resource "aws_eip_association" "dr" {
  provider      = aws.us-west-2
  instance_id   = aws_instance.dr.id
  allocation_id = aws_eip.dr.id
}

# Stop the instance after creation
resource "null_resource" "stop_instance" {
  depends_on = [aws_eip_association.dr]
  
  provisioner "local-exec" {
    command = "aws ec2 stop-instances --instance-ids ${aws_instance.dr.id} --region us-west-2"
  }
  
  # Only run once
  triggers = {
    instance_id = aws_instance.dr.id
  }
}

# Outputs
output "dr_instance_id" {
  description = "DR instance ID"
  value       = aws_instance.dr.id
}

output "dr_elastic_ip" {
  description = "Elastic IP for DR instance"
  value       = aws_eip.dr.public_ip
}

output "dr_eip_allocation_id" {
  description = "Elastic IP allocation ID"
  value       = aws_eip.dr.id
}

output "dr_ami_id_west" {
  description = "DR AMI ID in us-west-2"
  value       = aws_ami_copy.dr_ami_west.id
}

output "dr_ami_id_east" {
  description = "Source AMI ID in us-east-1"
  value       = aws_ami_from_instance.dr_ami.id
}

output "dr_vpc_id" {
  description = "DR VPC ID"
  value       = aws_vpc.dr.id
}

output "dr_subnet_id" {
  description = "DR public subnet ID"
  value       = aws_subnet.dr_public.id
}

output "dr_security_group_id" {
  description = "DR security group ID"
  value       = aws_security_group.dr.id
}

output "dr_iam_role_name" {
  description = "DR IAM role name for SSM access"
  value       = aws_iam_role.dr_ssm_role.name
}

output "dr_instance_profile_name" {
  description = "DR instance profile name"
  value       = aws_iam_instance_profile.dr_profile.name
}

output "monthly_cost_estimate" {
  description = "Estimated monthly cost (instance stopped)"
  value       = "~$8.50 (100GB EBS + AMI storage, no NAT Gateway)"
}

output "activation_command" {
  description = "Command to start DR instance"
  value       = "aws ec2 start-instances --instance-ids ${aws_instance.dr.id} --region us-west-2"
}

output "ssm_connect_command" {
  description = "Command to connect via SSM after instance is started"
  value       = "aws ssm start-session --target ${aws_instance.dr.id} --region us-west-2"
}

output "dns_update_reminder" {
  description = "DNS update instructions"
  value       = "Update DigitalOcean A records to: ${aws_eip.dr.public_ip}"
}
