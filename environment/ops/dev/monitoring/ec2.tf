resource "aws_instance" "monitoring_server" {

  ami           = "ami-0c02fb55956c7d316"
  instance_type = var.instance_type

  iam_instance_profile = aws_iam_instance_profile.monitoring_profile.name

  vpc_security_group_ids = [
    aws_security_group.monitoring_sg.id
  ]

  user_data = file("user-data.sh")

  tags = {
    Name = "grafana-prometheus-monitoring"
  }

}
