# /environments/dev/compute/outputs.tf

output "ec2_instance_id" {
  description = "The ID of the created EC2 instance."
  value       = module.ec2_instance.id
}

output "ec2_instance_public_ip" {
  description = "The public IP address of the EC2 instance."
  value       = module.ec2_instance.public_ip
}

output "ec2_instance_private_ip" {
  description = "The private IP address of the EC2 instance."
  value       = module.ec2_instance.private_ip
}

output "ec2_security_group_id" {
  description = "The ID of the security group attached to the instance."
  value       = module.ec2_sg.security_group_id
}
# environments/dev/compute/outputs.tf
