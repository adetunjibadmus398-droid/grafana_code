# environments/dev/variables.tf
# Defines input variables specific to the 'dev' environment.

variable "vpc_cidr" {
  description = "The CIDR block for the dev VPC."
  type        = string
  default     = "10.10.0.0/16" # Dev specific VPC CIDR
}


variable "dev_vpc_id" {
  description = "DEV VPC."
  type        = string
  default     = "vpc-04c90232f7a7dacdb" # Dev specific VPC 
}
variable "aws_region" {
  description = "AWS Region"
  type        = string
  default     = "us-east-1"
}

variable "environment_name" {
  description = "The name of the current environment."
  type        = string
  default     = "dev" # Default for this environment
}

variable "public_subnet1" {
  description = "Public Subnet for Nat Gatway"
  type        = string
  default     =  "subnet-04d22f1eac26d66c4"

}

variable "private_subnet1" {
  description = "Private Subnet for Nat Gatway"
  type        = string
  default     =  "subnet-0af057f25b30097a5"

}

variable "private_subnet_ids" { 
  description = "List of private subnet IDs for EKS worker nodes in the dev environment."
  type        = list(string)
  default     = [ "subnet-0af057f25b30097a5", "subnet-09bd3c3e0753dbfbb" ]
}

variable "tags" {
  description = "A map of common tags for dev environment resources."
  type        = map(string)
  default = {
    "ManagedBy"    = "Terraform"
    "CostCenter"   = "DEV001"
    "terraform"    = "true"
    "organization" = "Launch Legends"
    "environment"  = "dev"
  }
}

variable "client_vpn_endpoint_id" {
  description = "The Client VPN Endpoint ID for routing VPN traffic"
  type        = string
  default     = "cvpn-endpoint-05c79f88fcc736f24"
}

variable "vpn_client_cidr" {
  description = "CIDR block for VPN clients"
  type        = string
  default     = "10.12.0.0/22"
}