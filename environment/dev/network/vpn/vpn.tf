terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

locals {
  common_tags = {
    ManagedBy    = "Terraform"
    Organization = "Launch Legends"
    CostCenter   = "${upper(var.environment)}001"
    Terraform    = "true"
  }
}

# 1. Upload the Server Certificate and CA to AWS Certificate Manager (ACM)
resource "aws_acm_certificate" "server" {
  private_key      = file("./certs/vpn01.autheo.com.key")
  certificate_body = file("./certs/vpn01.autheo.com.crt")
  certificate_chain = file("./certs/ca.crt")

  tags = merge(local.common_tags, {
    Name        = "${var.environment}-ClientVPN-ServerCert"
    Environment = var.environment
  })
}

# 2. Define the Client VPN Endpoint
resource "aws_ec2_client_vpn_endpoint" "main" {
  description            = "${var.environment} Company Client VPN Endpoint"
  server_certificate_arn = aws_acm_certificate.server.arn
  client_cidr_block      = "10.12.0.0/22"
  
  # Apply security groups here instead
  security_group_ids     = [aws_security_group.vpn_access.id]

  authentication_options {
    type                           = "certificate-authentication"
    root_certificate_chain_arn = aws_acm_certificate.server.arn
  }

  connection_log_options {
    enabled               = true
    cloudwatch_log_group  = aws_cloudwatch_log_group.vpn_log_group.name
  }

  split_tunnel = true

  tags = merge(local.common_tags, {
    Name        = "${var.environment}-Company-Client-VPN"
    Environment = var.environment
  })
}
# 3. Associate the VPN with your private subnets
resource "aws_ec2_client_vpn_network_association" "main" {
  for_each                = toset(var.private_subnet_ids)
  client_vpn_endpoint_id  = aws_ec2_client_vpn_endpoint.main.id
  subnet_id               = each.value
 # security_groups         = [aws_security_group.vpn_access.id]  # Uncommented and applied
}

# 4. Authorize clients to access the VPC network
data "aws_vpc" "existing" {
  id = var.vpc_id
}

resource "aws_ec2_client_vpn_authorization_rule" "vpc_access" {
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.main.id
  target_network_cidr    = data.aws_vpc.existing.cidr_block
  authorize_all_groups   = true
  description            = "Allow ${var.environment} clients to access the VPC"
}

# 5. Create a Security Group to allow traffic from VPN clients to the VPC
resource "aws_security_group" "vpn_access" {
  name        = "${var.environment}-vpn-client-to-vpc-access"
  description = "Allows traffic from ${var.environment} VPN clients into the VPC"
  vpc_id      = var.vpc_id

  # Allow all traffic from VPN clients to resources inside the VPC.
  # You can make this more restrictive if needed.
  ingress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["10.12.0.0/22"]
  }

  # Allow all outbound traffic from the VPC back to the clients
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name        = "${var.environment}-vpn-client-access"
    Environment = var.environment
  })
}

# 6. Apply the security group to the network associations
#resource "aws_ec2_client_vpn_network_association" "sg_association" {
#  for_each                = toset(var.private_subnet_ids)
#  client_vpn_endpoint_id  = aws_ec2_client_vpn_endpoint.main.id
#  subnet_id               = each.value
  #security_groups         = [aws_security_group.vpn_access.id]

  # Ensure this happens after the initial association
#  depends_on = [aws_ec2_client_vpn_network_association.main]
#}


# 7. Setup CloudWatch logging
resource "aws_cloudwatch_log_group" "vpn_log_group" {
  name = "/aws/client-vpn/${var.environment}"
  retention_in_days = 7
}

#resource "aws_cloudwatch_log_stream" "vpn_log_stream" {
#  name           = "connections"
#  log_group_name = aws_cloudwatch_log_group.vpn_log_group.name
#}

# 8. Generate a random string to prepend to the VPN DNS name
# This helps prevent DNS caching issues with some clients.
resource "random_string" "vpn_dns_prefix" {
  length  = 16
  special = false
  upper   = false
}

output "vpn_dns_prefix" {
  description = "Random string to prepend to the VPN DNS name"
  value       = random_string.vpn_dns_prefix.result
}