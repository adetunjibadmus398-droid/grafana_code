variable "aws_region" {
  default = "us-east-1"
}

variable "instance_type" {
  default = "t3.large"
}

variable "subnet_id" {
  description = "Subnet where the monitoring EC2 will be deployed"
  type        = string
}
