# environments/dev/compute/ll-dev-autheo-web/variables.tf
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
  default     = "t3.medium"
}
variable "autheo_web_instance_name" {
  description = "The instance type for the dev EC2 instance."
  type        = string
  default     = "ll-dev-autheo-web"
}
variable "ami_id" {
  description = "The instance type for the dev EC2 instance."
  type        = string
  default     = "ami-05ffe3c48a9991133"
}
variable "dev_domain_name" {
  description = "The domain name for which the SSL certificate will be issued."
  type        = string
  default     = "dev.autheo.com" # subdomain
}
variable "public_subnet_ids" {
  description = "A list of public subnet IDs for the ALB."
  type        = list(string)
default = ["subnet-04d22f1eac26d66c4", "subnet-0a4297e98bb1bbc4d"]
}
variable "dev_autheo_web_acm_certificate_arn" {
  description = "The ARN of the ACM certificate for dev.autheo.com."
  type        = string
  default = "arn:aws:acm:us-east-1:134400980050:certificate/a35bcd46-7847-4013-990b-b5ac69c89943"
}

variable "dev_autheo_web_instance_id" { 
  description = "The Instance ID of the Dev Autheo Web EC2 instance to target."
  type        = string
  default     = "i-0831b2bb930d8bda7" # 
}

variable "dev_autheo_web_app_port" { 
  description = "The port on which the Dev Autheo Web application is listening (e.g., 80 or 3000)."
  type        = number
  default     = 80 
}

variable "dev_autheo_web_instance_sg_id" { 
  description = "The Security Group ID of the Dev Autheo Web EC2 instance."
  type        = string
  default = "sg-0a374d21a74b1c3b5"
}