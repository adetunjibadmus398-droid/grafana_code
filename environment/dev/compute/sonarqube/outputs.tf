output "sonarqube_instance_ip" {
  value = aws_instance.sonarqube.public_ip
}

output "sonarqube_public_ip" {
  description = "The public IP address of the SonarQube instance"
  value       = aws_eip.sonarqube_eip.public_ip
}