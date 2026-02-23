# Variables for Infosec01 Server EC2 Instance

variable "aws_region" {
  description = "The AWS region to deploy resources in."
  type        = string
  default     = "us-east-1"
}

variable "vpc_id" {
  description = "The ID of the VPC where the Infosec01 server will be deployed."
  type        = string
 default = "vpc-04c90232f7a7dacdb"
}

variable "subnet_id" {
  description = "The ID of the subnet to deploy the Infosec01 server into (preferably a private subnet)."
  type        = string
  default = "subnet-09bd3c3e0753dbfbb"
}

variable "instance_type" {
  description = "The EC2 instance type for the Infosec01 server."
  type        = string
  default     = "t3.large"
}

variable "allowed_internal_cidr" {
  description = "The CIDR block for your internal network allowed to access"
  type        = string
  default     = "10.10.0.0/16" # 
}
