variable "aws_region" {
  default = "us-east-1"
}

variable "ami_id" {
  default = "ami-0f3f13f145e66a0a3"
}
variable "instance_type" {
  default = "t3.medium"
}

variable "key_name" {
  description = "Name of the SSH key pair already created in AWS"
  type        = string
  default     = "dev-key"
}

variable "subnet_id" {
  description = "Subnet ID to launch the EC2 instance in"
  type        = string
  default     = "subnet-04d22f1eac26d66c4"
}

variable "vpc_id" {
  description = "VPC ID to associate the security group with"
  type        = string
  default     = "vpc-04c90232f7a7dacdb"
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to access ports (e.g. 22 and 9000)"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "map_roles" {
  description = "IAM roles to map in aws-auth configmap (optional)"
  type = list(object({
    rolearn  = string
    username = string
    groups   = list(string)
  }))
  default = [
    {
      rolearn  = ""
      username = ""
      groups   = ["system:masters"]
    },
  ]
}

/*
variable "map_users" {
  description = "IAM users to map in aws-auth configmap (optional)"
  type = list(object({
    userarn  = string
    username = string
    groups   = list(string)
  }))
  default = [
    {
      userarn  = ""
      username = ""
      groups   = ["system:masters"]
    }
  ]
}
*/