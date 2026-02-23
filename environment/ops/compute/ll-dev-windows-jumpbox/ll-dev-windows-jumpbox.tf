# This Terraform configuration creates a Windows EC2 jumpbox instance,
# its associated security group, IAM role, and a key pair to retrieve the admin password.

# --- AWS Provider Configuration ---
provider "aws" {
  region = var.aws_region
}

# --- Data Source: Get Latest Windows AMI ---
# This ensures we always use the latest Windows Server 2025 Base AMI.
data "aws_ami" "windows_2025_base" {
  most_recent = true
  owners      = ["801119661308"] # Amazon's official Windows AMI owner ID

  filter {
    name   = "name"
    values = ["Windows_Server-2025-English-Full-Base-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

# --- Key Pair for Windows Jumpbox ---
# This resource creates an SSH key pair in AWS. The private key is generated locally
# and used to decrypt the Windows administrator password.
resource "tls_private_key" "jumpbox_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "jumpbox_key_pair" {
  key_name   = "ll-dev-jumpbox-key" # Name of the key pair in AWS
  public_key = tls_private_key.jumpbox_key.public_key_openssh

  tags = {
    Name        = "ll-dev-jumpbox-key"
    Environment = "dev"
    Project     = "Jumpbox"
    ManagedBy   = "Terraform"
  }
}

# --- Security Group for Windows Jumpbox ---
# Allows RDP access from a specific CIDR block (e.g., your office IP)
# and outbound access to your applications (Jenkins, SonarQube, DID-web).
resource "aws_security_group" "jumpbox_sg" {
  name        = "ll-dev-jumpbox-sg"
  description = "Security group for Windows Jumpbox"
  vpc_id      = var.vpc_id

  # Ingress: Allow RDP from trusted IPs
  ingress {
    from_port   = 3389 # RDP port
    to_port     = 3389
    protocol    = "tcp"
    # IMPORTANT: Replace with your actual office IP or a secure CIDR block
    cidr_blocks = var.allowed_rdp_cidr_blocks
    description = "Allow RDP from trusted IPs"
  }

  # Egress: Allow outbound access to application ports and general internet
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1" # All protocols
    cidr_blocks = ["0.0.0.0/0"] # Allow all outbound traffic for general connectivity
    description = "Allow all outbound traffic"
  }

  tags = {
    Name        = "ll-dev-jumpbox-sg"
    Environment = "dev"
    Project     = "Jumpbox"
    ManagedBy   = "Terraform"
  }
}

# --- IAM Role for Windows Jumpbox ---
# This IAM role will be assumed by the EC2 instance.
resource "aws_iam_role" "jumpbox_role" {
  name = "ll-dev-jumpbox-ec2-role"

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
    Environment = "dev"
    Project     = "Jumpbox"
    ManagedBy   = "Terraform"
  }
}

# --- Attach AmazonSSMManagedInstanceCore Policy ---
# This managed policy grants the necessary permissions for the EC2 instance
# to be managed by AWS Systems Manager (SSM), allowing connection via Session Manager.
resource "aws_iam_role_policy_attachment" "jumpbox_ssm_policy_attachment" {
  role       = aws_iam_role.jumpbox_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# --- IAM Policy for Dev S3 Bucket Read Access ---
# This policy allows read-only access to the 'dev-operations-ll' S3 bucket.
resource "aws_iam_policy" "jumpbox_dev_s3_read_policy" {
  name        = "ll-dev-jumpbox-s3-read-policy"
  description = "Allows read-only access to the dev-operations-ll S3 bucket for the jumpbox."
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
          "arn:aws:s3:::ops-operations-ll", # Using bucket name directly
          "arn:aws:s3:::ops-operations-ll/*", # Using bucket name directly
          "arn:aws:s3:::dev-operations-ll", # Using bucket name directly
          "arn:aws:s3:::dev-operations-ll/*" # Using bucket name directly
        ]
      }
    ]
  })

  tags = {
    Environment = "dev"
    Project     = "Jumpbox"
    ManagedBy   = "Terraform"
  }
}

# --- Attach Dev S3 Read Policy to Jumpbox Role ---
resource "aws_iam_role_policy_attachment" "jumpbox_dev_s3_read_policy_attachment" {
  role       = aws_iam_role.jumpbox_role.name
  policy_arn = aws_iam_policy.jumpbox_dev_s3_read_policy.arn
}


# --- IAM Instance Profile for Windows Jumpbox ---
# An instance profile is a container for an IAM role that you can use to pass
# the role information to an EC2 instance.
resource "aws_iam_instance_profile" "jumpbox_profile" {
  name = "ll-dev-jumpbox-ec2-profile"
  role = aws_iam_role.jumpbox_role.name

  tags = {
    Environment = "dev"
    Project     = "Jumpbox"
    ManagedBy   = "Terraform"
  }
}

# --- Windows Jumpbox EC2 Instance ---
resource "aws_instance" "windows_jumpbox" {
  ami                         = "ami-0c9fb5d338f1eec43"
  instance_type               = var.instance_type
  key_name                    = aws_key_pair.jumpbox_key_pair.key_name
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.jumpbox_sg.id]
  associate_public_ip_address = true

  get_password_data         = true
  iam_instance_profile      = aws_iam_instance_profile.jumpbox_profile.name # Attached the IAM instance profile

  root_block_device {
    volume_size           = 100
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = {
    Name        = "ll-dev-windows-jumpbox"
    Environment = "dev"
    Project     = "Jumpbox"
    ManagedBy   = "Terraform"
    PlatformType = "Windows"
    vpc_id       = "vpc-04c90232f7a7dacdb"
  }
}

# --- Outputs ---
output "windows_jumpbox_id" {
  description = "The ID of the Windows Jumpbox EC2 instance."
  value       = aws_instance.windows_jumpbox.id
}

output "windows_jumpbox_public_ip" {
  description = "The Public IP address of the Windows Jumpbox EC2 instance."
  value       = aws_instance.windows_jumpbox.public_ip
}

output "windows_jumpbox_private_ip" {
  description = "The Private IP address of the Windows Jumpbox EC2 instance."
  value       = aws_instance.windows_jumpbox.private_ip
}

output "windows_jumpbox_admin_password" {
  description = "The initial administrator password for the Windows Jumpbox. DECRYPT THIS USING THE GENERATED PRIVATE KEY."
  value       = sensitive(rsadecrypt(aws_instance.windows_jumpbox.password_data, tls_private_key.jumpbox_key.private_key_pem))
  sensitive   = true
}

output "jumpbox_private_key_pem" {
  description = "The private key for the Windows Jumpbox, save this securely to decrypt the password."
  value       = sensitive(tls_private_key.jumpbox_key.private_key_pem)
  sensitive   = true
}
