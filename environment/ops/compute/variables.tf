# environments/ops/compute/variables.tf
variable "env" {
  description = "The deployment environment (e.g., ops, qa, prod)."
  type        = string
  default     = "ops" # Or you can provide it via -var="env=ops"
}

variable "aws_region" {
  description = "The AWS region to deploy resources in."
  type        = string
  default     = "us-east-1" # Adjust to your preferred region
}

variable "ec2_key_name" {
  description = "The name of the EC2 Key Pair to use for SSH access."
  type        = string
  default     = "ops-key" # Change this to your desired key pair name
}
variable "instance_name" {
  description = "The name for the EC2 instance in the ops environment."
  type        = string
  default     = "ll-ops-jenkins"
}
variable "instance_jenkins_node_name" {
  description = "The name for the EC2 instance in the ops environment."
  type        = string
  default     = "ll-ops-jenkins-node"
}

variable "instance_type" {
  description = "The instance type for the ops EC2 instance."
  type        = string
  default     = "t3.medium"
}

variable "ami_id" {
  description = "The AMI to use for the ops EC2 instance. If null, latest Amazon Linux 2 is used."
  type        = string
  default     = null # Uses latest Amazon Linux 2 by default in the module
}

variable "iam_instance_profile_name" {
  description = "Name of the IAM instance profile to attach to the ops EC2 instance."
  type        = string
  default     = "ll-ops-jenkins-ec2-profile"
}

variable "key_name" {
  description = "The name of the SSH key pair to associate with the ops EC2 instance."
  type        = string
  default     = "ops-key"
}

variable "allowed_ssh_cidr_blocks" {
  description = "A list of CIDR blocks to allow SSH access from."
  type        = list(string)
  default     = ["0.0.0.0/0"] # WARNING: This is open to the world. Restrict in a real environment.
}