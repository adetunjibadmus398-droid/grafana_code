# Variables for Windows Jumpbox EC2 Instance

variable "aws_region" {
  description = "The AWS region to deploy resources in."
  type        = string
  default     = "us-east-1"
}

variable "vpc_id" {
  description = "The ID of the VPC where the jumpbox will be deployed."
  type        = string
  default = "vpc-04c90232f7a7dacdb"
}

variable "subnet_id" {
  description = "The ID of the subnet to deploy the jumpbox into (public or private)."
  type        = string
  default = "subnet-0a4297e98bb1bbc4d"
}

variable "instance_type" {
  description = "The EC2 instance type for the Windows jumpbox."
  type        = string
  default     = "t3.large" # 
}

variable "allowed_rdp_cidr_blocks" {
  description = "A list of CIDR blocks allowed to RDP into the jumpbox. BE VERY SPECIFIC."
  type        = list(string)
  # IMPORTANT: Replace with your actual office IP or a specific secure range.
  # Example: default = ["203.0.113.0/24"]
  # DO NOT use "0.0.0.0/0" in production for RDP.
  default = ["173.54.135.134/32", "174.164.0.0/16", "216.147.125.246/32", "49.37.150.0/24", "49.37.151.0/24", "49.37.152.0/24", "49.37.153.0/24", "49.37.154.0/24", "49.37.155.0/24", "49.37.156.0/24", "49.37.157.0/24", "49.37.158.0/24", "49.37.159.0/24", "10.12.0.0/22","162.203.47.200/32",] # Placeholder, MUST BE CHANGED
}
