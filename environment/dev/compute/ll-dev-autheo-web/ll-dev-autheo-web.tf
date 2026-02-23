# environments/dev/compute/ll-dev-autheo-web-ec2.tf
# This file defines the EC2 instance, its associated IAM role, and security groups
# for the 'dev' environment.
provider "aws" {
  region = var.aws_region
}

locals {
  volume_type = "gp3"
  volume_size = "100"
}
# --- IAM Role for EC2 Instance ---
# This IAM role will be assumed by the EC2 instance. It grants permissions
# necessary for the instance to interact with other AWS services securely.



resource "aws_iam_role" "autheo_web_role" {
  name = "ll-dev-autheo-web-role"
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
resource "aws_iam_role_policy_attachment" "autheo_web_ssm_policy_attachment" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  role       = aws_iam_role.autheo_web_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# --- Inline Policy for S3 Read Access ---
# This inline policy grants read-only access to the S3 bucket where your
# software and scripts are stored. This is crucial for the EC2 instance
# to fetch necessary files during bootstrapping or operation.
resource "aws_iam_policy" "autheo_s3_read_policy" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  name = "ll-dev-autheo-s3-read-policy"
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

resource "aws_iam_role_policy_attachment" "autheo_web_s3_policy_attachment" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  role       = aws_iam_role.autheo_web_role.name
  policy_arn = aws_iam_policy.autheo_s3_read_policy.arn
}

# --- EC2 Instance Profile ---
# An instance profile is a container for an IAM role that you can use to pass
# the role information to an EC2 instance.
resource "aws_iam_instance_profile" "autheo_web_profile" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  name = "ll-dev-autheo-web-profile"
  role = aws_iam_role.autheo_web_role.name

  tags = {
    Environment = var.env
    Project     = "Autheo"
  }
}

module "autheo_web_sg" {


  source = "../../../../modules/security-group"

  name        = "${var.autheo_web_instance_name}-sg"
  description = "Security group for the ${var.autheo_web_instance_name} instance"
  vpc_id      = "vpc-04c90232f7a7dacdb" # Reference output from the vpc module
  # Ingress rule to allow SSH from another SG
  ingress_with_source_security_group_id = [
    {
      from_port                = 22
      to_port                  = 22
      protocol                 = "tcp"
      description              = "Allow SSH from SG"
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
    Name        = "ll-dev-autheo-web-sg"
    Environment = "dev"
  }
}




# Create the EC2 instance using our reusable module
module "autheo_web_instance" {
  source = "../../../../modules/ec2"

  #name         = var.autheo_instance_name
  name          = var.autheo_web_instance_name
  instance_type = var.instance_type
  key_name      = var.key_name
  ami_id        = var.ami_id

  root_block_device = [{
    volume_size           = local.volume_size
    volume_type           = local.volume_type
    encrypted             = true
    delete_on_termination = true # Optional: Set to true to delete the volume when the instance is terminated
  }]
  # Launch the instance into the first public subnet created by the VPC module
  #subnet_id = module.vpc.public_subnets[0]
  subnet_id = "subnet-04d22f1eac26d66c4"
  # Attach the security group we just created
  vpc_security_group_ids = [module.autheo_web_sg.security_group_id]

  # Attach the pre-existing IAM role
  # iam_instance_profile_name = var.iam_instance_profile_name
  iam_instance_profile_name = "ll-dev-autheo-web-profile"

  tags = {
    Name        = var.autheo_web_instance_name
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
              aws s3 cp s3://dev-operations-ll/scripts/user-data/autheo_ec2_user_data.sh .
              chmod +x authero_web_user_data.sh
              ./authero_web_ec2_user_data.sh
              # Your installation and configuration commands here
              EOF

}


#Create EIP
resource "aws_eip" "Autheo_Web_EIP" {
  #    lifecycle {
  #    prevent_destroy = true
  #    ignore_changes = all
  #  }
  domain     = "vpc"
  instance   = module.autheo_web_instance.id
  depends_on = [module.autheo_web_instance]
  tags = {
    Name        = "dev_autheo_web_eip"
    Environment = var.env
    App         = "Autheo"
    Project     = "Autheo"
    ManagedBy   = "Terraform"
    CostCenter  = "DEV001"
  }
}

# --- ACM Certificate Request ---
resource "aws_acm_certificate" "dev_autheo_com" {
  domain_name       = var.dev_domain_name
  validation_method = "DNS"

  tags = {
    Name        = "dev.autheo.com-ssl-cert"
    Environment = "dev"
    Project     = "Autheo"
    ManagedBy   = "Terraform"
  }

  lifecycle {
    create_before_destroy = true # Important for seamless certificate renewals
  }
}

# --- ACM Certificate Validation ---
# This resource waits for the ACM certificate to be validated.
# It outputs the CNAME records you need to add to your DigitalOcean DNS.
resource "aws_acm_certificate_validation" "dev_autheo_com_validation" {
  certificate_arn         = aws_acm_certificate.dev_autheo_com.arn
  # Using a splat expression to get all FQDNs, which is robust for sets
  validation_record_fqdns = aws_acm_certificate.dev_autheo_com.domain_validation_options[*].resource_record_name

  # Ensure this resource is created only after the CNAME records are available
  depends_on = [aws_acm_certificate.dev_autheo_com]
}

# --- Outputs for DNS Validation ---
# These outputs provide the CNAME records that you must manually add to DigitalOcean DNS
# to validate the ACM certificate.
output "acm_certificate_arn" {
  description = "The ARN of the ACM certificate."
  value       = aws_acm_certificate.dev_autheo_com.arn
}

output "acm_validation_cname_name" {
  description = "The CNAME record name for DNS validation (add this to DigitalOcean)."
  # Corrected: Convert set to list and access the first element
  value       = tolist(aws_acm_certificate.dev_autheo_com.domain_validation_options)[0].resource_record_name
}

output "acm_validation_cname_value" {
  description = "The CNAME record value for DNS validation (add this to DigitalOcean)."
  # Corrected: Convert set to list and access the first element
  value       = tolist(aws_acm_certificate.dev_autheo_com.domain_validation_options)[0].resource_record_value
}
