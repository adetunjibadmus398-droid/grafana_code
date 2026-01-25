# EC2 Instance Outputs
output "instance_az1_id" {
  description = "ID of EC2 instance in AZ1"
  value       = module.ec2_instance_az1.id
}

output "instance_az1_private_ip" {
  description = "Private IP of EC2 instance in AZ1"
  value       = module.ec2_instance_az1.private_ip
}

output "instance_az2_id" {
  description = "ID of EC2 instance in AZ2"
  value       = module.ec2_instance_az2.id
}

output "instance_az2_private_ip" {
  description = "Private IP of EC2 instance in AZ2"
  value       = module.ec2_instance_az2.private_ip
}

# ALB Outputs
output "alb_dns_name" {
  description = "DNS name of the load balancer"
  value       = module.alb.dns_name
}

output "alb_arn" {
  description = "ARN of the load balancer"
  value       = module.alb.arn
}

output "target_group_arn" {
  description = "ARN of the target group"
  value       = module.alb.target_groups["ex-instance"].arn
}

# Security Group Outputs
output "ec2_security_group_id" {
  description = "ID of EC2 security group"
  value       = module.autheo_ec2_sg.security_group_id
}

output "alb_security_group_id" {
  description = "ID of ALB security group"
  value       = module.autheo_alb_sg.security_group_id
}

# IAM Outputs
output "iam_role_name" {
  description = "Name of IAM role"
  value       = module.ec2_instance_az1.iam_role_name
}

output "iam_instance_profile_id" {
  description = "ID of IAM instance profile"
  value       = module.ec2_instance_az1.iam_instance_profile_id
}
