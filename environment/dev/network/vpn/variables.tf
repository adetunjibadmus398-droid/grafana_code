variable "aws_region" {
  description = "The AWS region to deploy resources in."
  type        = string
  default     = "us-east-1"
}

variable "vpc_id" {
  description = "The ID of your existing VPC."
  type        = string
  default     = "vpc-04c90232f7a7dacdb"
}

variable "private_subnet_ids" {
  description = "A list of private subnet IDs to associate the VPN with."
  type        = list(string)
  default     = ["subnet-0af057f25b30097a5", "subnet-09bd3c3e0753dbfbb"]
}
variable "environment" {
  description = "The name of the environment (e.g., dev, qa, prod)."
  type        = string
  default     = "dev"
}
