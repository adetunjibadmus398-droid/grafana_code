resource "aws_instance" "monitoring" {

  ami           = "ami-02dfbd4ff395f2a1b"
  instance_type = var.instance_type

  iam_instance_profile = aws_iam_instance_profile.monitoring_profile.name

  vpc_security_group_ids = [
    aws_security_group.monitoring_sg.id
  ]

  user_data = file("user-data.sh")

  tags = {
    Name = "observability-compose2"
  }
}

