resource "aws_iam_instance_profile" "monitoring_profile" {

  name = "monitoring-instance-profile"
  role = aws_iam_role.monitoring_role.name

}
