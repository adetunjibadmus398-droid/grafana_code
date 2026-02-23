variable "env" {
  description = "The deployment environment (e.g., dev, qa, prod)."
  type        = string
  default     = "dev" # Or you can provide it via -var="env=dev"
}

variable "aws_region" {
  description = "The AWS region to deploy resources in."
  type        = string
  default     = "us-east-1" # Adjust to your preferred region
}
variable "vpc_id" {
  description = "The AWS VPC ID to deploy resources in."
  type        = string
  default     = "vpc-04c90232f7a7dacdb" # Adjust to your preferred region
}
variable "private_subnet_ids" {
  description = "List of private subnet IDs for EKS worker nodes in the dev environment."
  type        = list(string)
  default     = ["subnet-0af057f25b30097a5", "subnet-09bd3c3e0753dbfbb"]
}
variable "key_name" {
  description = "The name of the EC2 Key Pair to use for SSH access."
  type        = string
  default     = "dev-key" # Change this to your desired key pair name
}

variable "instance_type" {
  description = "The instance type for the dev EC2 instance."
  type        = string
  default     = "r5.xlarge"
}
variable "autheo_test_net_instance_name" {
  description = "The instance type for the dev EC2 instance."
  type        = string
  default     = "ll-dev-autheo-test-net"
}
variable "ami_id" {
  description = "The instance type for the dev EC2 instance."
  type        = string
  default     = "ami-05ffe3c48a9991133"
}