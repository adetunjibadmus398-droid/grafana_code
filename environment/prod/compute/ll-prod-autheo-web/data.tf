# data "aws_ami" "amazon_linux" {
#   most_recent = true
#   owners      = ["amazon"]
#   name_regex  = "^al2023-ami-2023.*-x86_64"
# }


data "aws_vpc" "existing" {
  id = "vpc-0115160920b34e91b"
}

data "aws_subnets" "public" {
  filter {
    name   = "subnet-id"
    values = ["subnet-0113c087da239582a", "subnet-0597bf253f5a3e6e1"]
  }
}