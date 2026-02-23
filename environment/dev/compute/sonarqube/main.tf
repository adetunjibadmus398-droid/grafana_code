provider "aws" {
  region = var.aws_region
}


resource "aws_security_group" "sonarqube_sg" {
  name        = "ll-dev-sonarqube-sg"
  description = "Allow SonarQube access"
  vpc_id      = var.vpc_id


  ingress {
    from_port   = 9000
    to_port     = 9000
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}


# --- IAM Role for EC2 Instance ---
# This IAM role will be assumed by the EC2 instance. It grants permissions
# necessary for the instance to interact with other AWS services securely.
resource "aws_iam_role" "sonarqube_ec2_role" {
  name = "ll-dev-sonarqube-ec2-role"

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
    Environment = "dev"
    Project     = "SonarQube"
  }
}

# --- Attach AmazonSSMManagedInstanceCore Policy ---
# This managed policy grants the necessary permissions for the EC2 instance
# to be managed by AWS Systems Manager (SSM), allowing you to connect via Session Manager.
resource "aws_iam_role_policy_attachment" "ssm_policy_attachment" {
  role       = aws_iam_role.sonarqube_ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# --- Inline Policy for S3 Read Access ---
# This inline policy grants read-only access to the S3 bucket where your
# software and scripts are stored. This is crucial for the EC2 instance
# to fetch necessary files during bootstrapping or operation.
resource "aws_iam_role_policy" "s3_read_policy" {
  name = "ll-dev-sonarqube-s3-read-policy"
  role = aws_iam_role.sonarqube_ec2_role.id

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
        Resource = [
          "arn:aws:s3:::dev-operations-ll",
          "arn:aws:s3:::dev-operations-ll/*",
          "arn:aws:s3:::ops-operations-ll",
          "arn:aws:s3:::ops-operations-ll/*",
        ]
      },
    ]
  })
}

# --- EC2 Instance Profile ---
# An instance profile is a container for an IAM role that you can use to pass
# the role information to an EC2 instance.
resource "aws_iam_instance_profile" "sonarqube_ec2_profile" {
  name = "ll-dev-sonarqube-ec2-profile"
  role = aws_iam_role.sonarqube_ec2_role.name

  tags = {
    Environment = "dev"
    Project     = "SonarQube"
    App         = "SonarQube"
    ManagedBy   = "Terraform"
    CostCenter  = "DEV001"
    PlatformType = "Linux"
    vpc_id       = "vpc-04c90232f7a7dacdb"
  }
}

resource "aws_instance" "sonarqube" {
    lifecycle {
    prevent_destroy = true
    ignore_changes = all
  }
  ami                         = var.ami_id
  instance_type               = var.instance_type
  key_name                    = var.key_name
  subnet_id                   = var.subnet_id
  security_groups             = [aws_security_group.sonarqube_sg.id]
  associate_public_ip_address = true
  iam_instance_profile        = aws_iam_instance_profile.sonarqube_ec2_profile.name
  root_block_device {
    volume_size = 50    # 50 GB
    volume_type = "gp3" # GP3 volume type
    encrypted   = true  # Enable encryption
  }

  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              yum install -y tar unzip zip
              amazon-linux-extras install docker -y
              service docker start
              usermod -aG docker ec2-user
              curl -L "https://github.com/docker/compose/releases/download/v2.24.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
              chmod +x /usr/local/bin/docker-compose

              mkdir -p /opt/sonarqube
              cat <<EOF2 > /opt/sonarqube/docker-compose.yml
              version: '3.8'
              services:
                sonarqube:
                   image: sonarqube:lts-community
                  container_name: sonarqube
                  ports:
                    - "9000:9000"
                  restart: unless-stopped
                  environment:
                    - SONAR_ES_BOOTSTRAP_CHECKS_DISABLE=true
                  volumes:
                    - sonarqube_data:/opt/sonarqube/data
                    - sonarqube_extensions:/opt/sonarqube/extensions
                    - sonarqube_logs:/opt/sonarqube/logs
                        # Optional: Add resource limits for better performance
                  deploy:
                    resources:
                      limits:
                        memory: 2G
                      reservations:
                        memory: 1G
              volumes:
                sonarqube_data:
                sonarqube_extensions:
                sonarqube_logs:
              EOF2

              cd /opt/sonarqube
              #docker-compose up -d --restart unless-stopped
              aws s3 cp s3://dev-operations-ll/scripts/user-data/sonarqube_ec2_user_data.sh .
              chmod +x sonarqube_ec2_user_data.sh
              ./sonarqube_ec2_user_data.sh
            EOF

  tags = {
    Name = "ll-dev-sonarqube"
    Environment = "dev"
    Project     = "SonarQube"
    App         = "SonarQube"
    ManagedBy   = "Terraform"
    CostCenter  = "DEV001"
  }
}

resource "aws_eip" "sonarqube_eip" {
    lifecycle {
    prevent_destroy = true
    ignore_changes = all
  }
  instance = aws_instance.sonarqube.id

  tags = {
    Name        = "dev_sonarqube_eip"
    Environment = "dev"
    Project     = "SonarQube"
    App         = "SonarQube"
    ManagedBy   = "Terraform"
    CostCenter  = "DEV001"
  }
}