# environments/ops/compute/ll-ops-jenkins-ec2.tf
# This file defines the EC2 instance, its associated IAM role, and security groups
# for the 'ops' environment.

# --- Data Source: Fetch S3 Bucket ARN from Storage Backend ---
# This data source allows us to retrieve outputs from the 'ops/storage' Terraform state,
# specifically the S3 bucket ARN needed for EC2 instance permissions.
data "terraform_remote_state" "storage" {
  backend = "s3"
  config = {
    bucket = "launch-legends-global-tf-state-bootstrap" # Assumes a bucket named like 'terraform-state-bucket-for-ops'
    key    = "dev/storage/terraform.tfstate"            # Path to the storage state file
    region = var.aws_region
    # You might need to configure AWS credentials for accessing the remote state
    # if not already configured in your environment or provider block.
  }
}



# --- IAM Role for EC2 Instance ---
# This IAM role will be assumed by the EC2 instance. It grants permissions
# necessary for the instance to interact with other AWS services securely.
resource "aws_iam_role" "jenkins_ec2_role" {
  name = "ll-ops-jenkins-ec2-role"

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
    Project     = "Jenkins"
  }
}

# --- Attach AmazonSSMManagedInstanceCore Policy ---
# This managed policy grants the necessary permissions for the EC2 instance
# to be managed by AWS Systems Manager (SSM), allowing you to connect via Session Manager.
resource "aws_iam_role_policy_attachment" "ssm_policy_attachment" {
  role       = aws_iam_role.jenkins_ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}
resource "aws_iam_role_policy_attachment" "ecr_policy_attachment" {
  role       = aws_iam_role.jenkins_ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryFullAccess"
}
# --- Inline Policy for S3 Read Access ---
# This inline policy grants read-only access to the S3 bucket where your
# software and scripts are stored. This is crucial for the EC2 instance
# to fetch necessary files during bootstrapping or operation.
resource "aws_iam_role_policy" "s3_read_policy" {
  name = "ll-ops-jenkins-s3-read-policy"
  role = aws_iam_role.jenkins_ec2_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ]
        Effect = "Allow"
        #   # Updated: Hardcoded S3 Bucket ARN
        Resource = [
          "arn:aws:s3:::ops-operations-ll",
          "arn:aws:s3:::ops-operations-ll/*",
          "arn:aws:s3:::dev-operations-ll",
          "arn:aws:s3:::dev-operations-ll/*",
          "arn:aws:s3:::launch-legends-global-tf-state-bootstrap",
          "arn:aws:s3:::launch-legends-global-tf-state-bootstrap/*"
        ]
      },
    ]
  })
}

# --- EC2 Instance Profile ---
# An instance profile is a container for an IAM role that you can use to pass
# the role information to an EC2 instance.
resource "aws_iam_instance_profile" "jenkins_ec2_profile" {
  name = "ll-ops-jenkins-ec2-profile"
  role = aws_iam_role.jenkins_ec2_role.name

  tags = {
    Environment = var.env
    Project     = "OpenLab"
  }
}

module "ec2_sg" {
  source = "../../../modules/security-group"

  name        = "${var.instance_name}-sg"
  description = "Security group for the ${var.instance_name} instance"
  vpc_id      = "vpc-04c90232f7a7dacdb" # Reference output from the vpc module

  # Ingress rule to allow SSH from a specific IP
  ingress_with_cidr_blocks = [
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      description = "Allow SSH access from 173.54.2.20"
      cidr_blocks = "173.54.2.20/32"
    },
    {
      from_port   = 8080
      to_port     = 8080
      protocol    = "tcp"
      cidr_blocks = "10.10.100.0/24"
      description = "Allow Jenkins UI access from 10.10.100.0/24"
    },
    {
      from_port   = 8080
      to_port     = 8080
      protocol    = "tcp"
      cidr_blocks = "10.10.101.0/24"
      description = "Allow Jenkins UI access from 10.10.101.0/24"
    },
    {
      from_port   = 8080
      to_port     = 8080
      protocol    = "tcp"
      cidr_blocks = "10.10.1.0/24"
      description = "Allow Jenkins UI access from 10.10.100.0/24"
    },
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = "10.10.100.0/24"
      description = "Allow SSH access from 10.10.100.0/24"
    },
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = "10.10.101.0/24"
      description = "Allow SSH access from 10.10.101.0/24"
    },
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = "10.10.1.0/24"
      description = "Allow SSH access from 10.10.1.0/24"
    },
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = "10.12.0.0/22"
      description = "Allow SSH access from DEV VPN Client"
    },
    {
      from_port   = 8080
      to_port     = 8080
      protocol    = "tcp"
      cidr_blocks = "10.12.0.0/22"
      description = "Allow 8080 access from DEV VPN Client"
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
    Name        = "${var.instance_name}-sg"
    Environment = "ops"
  }
}


locals {
  env                       = "ops"
  aws_region                = "us-east-1"
  ami_id                    = "ami-0dd239e274077553a"
  key_name                  = "ops-key"
  ec2_key_name              = "ops-key"
  iam_instance_profile_name = "ll-ops-jenkins-ec2-profile"
  instance_name             = "ll-ops-jenkins"
  instance_type             = "t3.medium"
  subnet_id                 = "subnet-0af057f25b30097a5"
  volume_type               = "gp3"
  volume_size               = "100"
}

# Create the EC2 instance using our reusable module
module "ec2_instance" {
  source = "../../../modules/ec2"

  #name          = var.instance_name
  name          = local.instance_name
  instance_type = local.instance_type
  key_name      = local.key_name
  ami_id        = local.ami_id

  root_block_device = [{
    volume_size           = local.volume_size
    volume_type           = local.volume_type
    encrypted             = true
    delete_on_termination = true # Optional: Set to true to delete the volume when the instance is terminated
  }]

  # Launch the instance into the first public subnet created by the VPC module
  #subnet_id = module.vpc.public_subnets[0]
  subnet_id = local.subnet_id
  # Attach the security group we just created
  vpc_security_group_ids = [module.ec2_sg.security_group_id]

  # Attach the pre-existing IAM role
  # iam_instance_profile_name = var.iam_instance_profile_name
  iam_instance_profile_name = local.iam_instance_profile_name

  tags = {
    Name        = "ll-ops-jenkins"
    Environment = var.env
    App         = "Jenkins"
    Project     = "Autheo"
    ManagedBy   = "Terraform"
    CostCenter  = "OPS001"
    PlatformType = "Linux"
    vpc_id       = "vpc-04c90232f7a7dacdb"
  }
  user_data = <<-EOF
              #!/bin/bash
              cd /root
              yum install -y unzip 
              sudo yum install -y https://s3.amazonaws.com/ec2-downloads-windows/SSMAgent/latest/linux_amd64/amazon-ssm-agent.rpm
              sudo systemctl status amazon-ssm-agent
              sudo systemctl enable amazon-ssm-agent
              sudo systemctl start amazon-ssm-agent
              curl "https://s3.amazonaws.com/aws-cli/awscli-bundle-1.16.312.zip" -o "awscli-bundle.zip"
              unzip awscli-bundle.zip
              ./awscli-bundle/install -b ~/bin/aws
              aws s3 cp s3://ops-operations-ll/scripts/user-data/jenkins_user_data.sh .
              chmod +x jenkins_user_data.sh
              ./jenkins_user_data.sh
              # Your installation and configuration commands here
              EOF

}


# --- SSH Key Pair in AWS (continued from previous update) ---
# This resource registers your public key with AWS. The private key should be managed locally.
resource "aws_key_pair" "web_server_key" {
  key_name = var.ec2_key_name
  # IMPORTANT: Replace the dummy public_key value below with your actual SSH public key string.
  # Example: public_key = file("~/.ssh/your_ssh_key_name.pub")
  public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCojc4pA8upSVkx8SbJut9rKpCd5xs+aQE1ROWvVzOPQsD55yxDuDkseaq1MJrfSZbm7SqVtAzIIdv9WvVBUvL8kQ96C7bzN0dUnXVDhn+gZaMfuOSlqlrfQqsxVbW8v33ZpHrrERK8H2/5GeJbrDYBZB+JQX7cWtxr+CasoVIKizmW1quTO3b3HODZ82/WIHOpYjOC47KNXQEtWyHj46gBOMF7R97YAuKxWqt3CA8KrMwFnwJtcPvcpp/s4+o3Wq0zkhEESgSweCTyi6N81a02LfR4tOuE2QoRH4/Osb2vR8K+YarSe6XkPVVdsxmnY3rOvb81TAtzGCtb9dMjc/D30flPl57tU5zQtP+l0lJ/VX3F3yWyQJbySeAISZpFkZ4Mj6F6PYkCNvcjZFd0lUJ1I2TZ6PBfdtyJsdahOX1gZNwmoeFki/OCVwxaeU4pJW5eve8+ph4Jqh0uBVrZSHBZwbIfo9vnA2E6SJzIv+p0Q5LZbXMuamPWgHggE2UpXN2PAAlFezOZFP2wNc/axNRe9ACC3iL8rtVTTBlIMWK/yqJsayAREIiRXfP4UzYpLPks3yiKBmuniEEUbjkLSw7sXb0rUZuJiMIcFqSEaD6H0EhhSfDEIjw8KXJfboJWfYmY6YMJySlBGtWeHF7po0BrLel2Kwk/zxD8oaY+9uFYww=="
}

resource "aws_iam_policy" "ops_jenkins_user_access" {
  name        = "ops-jenkins-user-acesss"
  description = "Allow SSM access to a single EC2 instance only"
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid    = "AllowSSMSessionAccessToOwnSession"
        Effect = "Allow"
        Action = [
          "ssm:StartSession",
          "ssm:DescribeSessions",
          "ssm:GetSession",
          "ssm:TerminateSession"
        ]
        Resource = "arn:aws:ssm:*:*:session/$${aws:username}"
      },
      {
        Sid    = "AllowStartSessionToTaggedInstance"
        Effect = "Allow"
        Action = [
          "ssm:StartSession"
        ]
        Resource = [
          "arn:aws:ec2:us-east-1:134400980050:instance/i-09de908b9c56aa8e4",
          "arn:aws:ec2:us-east-1:134400980050:instance/i-05eedc6a419748cb3",
          "arn:aws:ec2:us-east-1:134400980050:instance/i-03bdcc0916574f36a"
        ]
      },
      {
        Sid      = "AllowSSMDocumentAccess"
        Effect   = "Allow"
        Action   = "ssm:StartSession"
        Resource = "arn:aws:ssm:*:*:document/AWS-StartSSHSession"
      },
      {
        "Effect" : "Allow",
        "Action" : "ssm:StartSession",
        "Resource" : "arn:aws:ssm:*:*:document/*"
      },

      {
        Sid      = "AllowPortForwardingSessionDocument"
        Effect   = "Allow"
        Action   = "ssm:StartSession"
        Resource = "arn:aws:ssm:*:*:document/AWS-StartPortForwardingSession"
      },
      {
        "Sid" : "AllowSSMDescribeInstanceInfo",
        "Effect" : "Allow",
        "Action" : "ssm:DescribeInstanceInformation",
        "Resource" : "*"
      },
      {
        Sid    = "AllowDescribeInstances"
        Effect = "Allow"
        Action = [
          "ssm:DescribeInstanceInformation",
          "ec2:DescribeInstances"
        ]
        Resource = "*"
      }
    ]
  })
}
