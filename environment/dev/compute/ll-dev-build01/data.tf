# data "aws_ami" "amazon_linux" {
#   most_recent = true
#   owners      = ["amazon"]
#   name_regex  = "^al2023-ami-2023.*-x86_64"
# }


data "aws_vpc" "existing" {
  id = "vpc-0115160920b34e91b"
}

data "aws_subnets" "private" {
  filter {
    name   = "subnet-id"
    values = ["subnet-0af057f25b30097a5", "subnet-09bd3c3e0753dbfbb"]
  }
}