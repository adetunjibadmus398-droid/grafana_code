module "ec2_instance" {
  source = "git::ssh://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//ec2?ref=ec2-v0.1.0"

  name = "ll-dev-build01"

  instance_type          = "t3.large"
  key_name               = "dev-key"
  subnet_id              = "subnet-08a0a9f626dbd7b4c"
  vpc_security_group_ids = [module.did_ec2_sg.security_group_id]
  ami                    = "ami-05ffe3c48a9991133"

  iam_role_use_name_prefix = false

  iam_role_name = "ll-dev-build01-role"

  root_block_device = {
    size = 100
  }

  create_security_group = false

  tags = {
    Name        = "ll-dev-build01"
    Environment = "dev"
    App         = "Did"
    Project     = "Did"
    ManagedBy   = "Terraform"
    CostCenter  = "DEV001"
  }

  create_iam_instance_profile = true
  iam_role_description        = "IAM role for EC2 instance"
  iam_role_policies = {
    AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
    CustomS3Policy               = aws_iam_policy.custom.arn

  }

      user_data = <<-EOF
              <powershell>
              # Set error handling
              $ErrorActionPreference = "Stop"
              
              # Install SSM Agent (if not already installed)
              $SSMAgentInstalled = Get-Service -Name "AmazonSSMAgent" -ErrorAction SilentlyContinue
              if (-not $SSMAgentInstalled) {
                  $SSMInstallerUrl = "https://s3.amazonaws.com/ec2-downloads-windows/SSMAgent/latest/windows_amd64/AmazonSSMAgentSetup.exe"
                  $InstallerPath = "C:\AmazonSSMAgentSetup.exe"
                  
                  Invoke-WebRequest -Uri $SSMInstallerUrl -OutFile $InstallerPath
                  Start-Process -FilePath $InstallerPath -ArgumentList "/S" -Wait
                  Remove-Item -Path $InstallerPath -Force
                  
                  Start-Service -Name "AmazonSSMAgent"
                  Set-Service -Name "AmazonSSMAgent" -StartupType Automatic
              }
              
              # Download and execute script from S3
              Set-Location C:\
              aws s3 cp s3://dev-operations-ll/scripts/user-data/build01_user_data.ps1 .
              
              # Execute the downloaded script
              .\build01_user_data.ps1
              
              # Your installation and configuration commands here
              </powershell>
      EOF
}

resource "aws_iam_policy" "custom" {
  name        = "ll-dev-build01-s3-read-policy"
  description = "A custom policy for specific S3 access"

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "s3:GetObject",
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ],
        Resource = [
          "arn:aws:s3:::dev-operations-ll",
          "arn:aws:s3:::dev-operations-ll/*"
        ]
      }
    ]
  })
}





module "build01_ec2_sg" {
  source = "git::ssh://git@github.com/autheo-network/launchlegends-aws-terraform-modules.git//security_group?ref=security_group-v0.1.0"

  name            = "ll-dev-build01-sg"
  description     = "Security group for ll-dev-build01-web- instance"
  vpc_id          = "vpc-0115160920b34e91b"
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
      from_port   = 5002
      to_port     = 5002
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
      from_port   = 3004
      to_port     = 3004
      protocol    = "tcp"
      description = "Allow Web access"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 0
      to_port     = 65535
      protocol    = "tcp"
      description = "Allow all ports for Windows Jumpbox"
      cidr_blocks = "10.10.101.52/32"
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
    }
  ]

  ingress_with_source_security_group_id = [
    {
      from_port                = 80
      to_port                  = 80
      protocol                 = "tcp"
      description              = "Allow http access from ALB"
      source_security_group_id = module.did_alb_sg.security_group_id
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