# environments/dev/compute/variables.tf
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
  default     = [ "subnet-0af057f25b30097a5", "subnet-09bd3c3e0753dbfbb" ]
}
variable "ec2_key_name" {
  description = "The name of the EC2 Key Pair to use for SSH access."
  type        = string
  default     = "dev-key" # Change this to your desired key pair name
}
variable "instance_type" {
  description = "The instance type for the dev EC2 instance."
  type        = string
  default     = "t3.large"
}
variable "ami_id" {
  description = "The AMI to use for the dev EC2 instance. If null, latest Amazon Linux 2 is used."
  type        = string
  default     = null # Uses latest Amazon Linux 2 by default in the module
}

variable "key_name" {
  description = "The name of the SSH key pair to associate with the dev EC2 instance."
  type        = string
  default     = "dev-key"
}

variable "allowed_ssh_cidr_blocks" {
  description = "A list of CIDR blocks to allow SSH access from."
  type        = list(string)
  default     = ["0.0.0.0/0"] # WARNING: This is open to the world. Restrict in a real environment.
}
variable "cluster_name" {
  description = "Name of the EKS cluster for the dev environment."
  type        = string
  default     = "ll-dev-eks-01"
}

variable "eks_cluster_version" {
  description = "Kubernetes version for the EKS cluster in dev."
  type        = string
  default     = "1.33" # Consider latest stable version
}
variable "desired_node_size" {
  description = "Desired number of worker nodes in the EKS cluster for dev."
  type        = number
  default     = 3
}

variable "max_node_size" {
  description = "Maximum number of worker nodes in the EKS cluster for dev."
  type        = number
  default     = 3
}

variable "min_node_size" {
  description = "Minimum number of worker nodes in the EKS cluster for dev."
  type        = number
  default     = 1
}

variable "tags" {
  description = "A map of tags to assign to the resources for dev environment."
  type        = map(string)
  default = {
    Environment = "dev"
    Project     = "Authero"
  }
}

variable "initial_cluster_admin_user" {
  description = "The IAM user name (not ARN) for the EKS initial admin access."
  type        = string
  default     = "wkhan" # <--- IMPORTANT: Change this to your actual IAM user name
}