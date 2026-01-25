# AWS Resource Groups for OS Types
# Groups instances by Environment and OS tags

# Resource Group for Amazon Linux instances
resource "aws_resourcegroups_group" "amazon_linux" {
  name        = "clamav-amazonlinux-${var.environment}"
  description = "Amazon Linux instances in ${var.environment} environment for ClamAV auto-install"

  resource_query {
    query = jsonencode({
      ResourceTypeFilters = ["AWS::EC2::Instance"]
      TagFilters = [
        {
          Key    = "Environment"
          Values = [var.environment]
        },
        {
          Key    = "OS"
          Values = ["AmazonLinux"]
        }
      ]
    })
  }

  tags = {
    Name        = "clamav-amazonlinux-${var.environment}"
    Environment = var.environment
    Purpose     = "ClamAV auto-install targeting"
  }
}

# Resource Group for Oracle Linux instances
resource "aws_resourcegroups_group" "oracle_linux" {
  name        = "clamav-oraclelinux-${var.environment}"
  description = "Oracle Linux instances in ${var.environment} environment for ClamAV auto-install"

  resource_query {
    query = jsonencode({
      ResourceTypeFilters = ["AWS::EC2::Instance"]
      TagFilters = [
        {
          Key    = "Environment"
          Values = [var.environment]
        },
        {
          Key    = "OS"
          Values = ["OracleLinux"]
        }
      ]
    })
  }

  tags = {
    Name        = "clamav-oraclelinux-${var.environment}"
    Environment = var.environment
    Purpose     = "ClamAV auto-install targeting"
  }
}

# Resource Group for Windows instances
resource "aws_resourcegroups_group" "windows" {
  name        = "clamav-windows-${var.environment}"
  description = "Windows Server instances in ${var.environment} environment for Windows Defender auto-config"

  resource_query {
    query = jsonencode({
      ResourceTypeFilters = ["AWS::EC2::Instance"]
      TagFilters = [
        {
          Key    = "Environment"
          Values = [var.environment]
        },
        {
          Key    = "OS"
          Values = ["Windows"]
        }
      ]
    })
  }

  tags = {
    Name        = "clamav-windows-${var.environment}"
    Environment = var.environment
    Purpose     = "Windows Defender auto-config targeting"
  }
}
