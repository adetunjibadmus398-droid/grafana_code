# data "aws_ami" "amazon_linux" {
#   most_recent = true
#   owners      = ["amazon"]
#   name_regex  = "^al2023-ami-2023.*-x86_64"
# }


data "aws_vpc" "existing" {
  id = "vpc-0eb0dc393870a214a"
}

data "aws_subnets" "public" {
  filter {
    name   = "subnet-id"
   # values = ["subnet-0712894115d985b9a", "subnet-0b03ea20cdc8c0346", "subnet-04ae651081b889d07"]
   values = ["subnet-0712894115d985b9a", "subnet-0b03ea20cdc8c0346"]
  }
 }
 data "aws_subnets" "private" {
  filter {
    name   = "subnet-id"
   # values = ["subnet-0712894115d985b9a", "subnet-0b03ea20cdc8c0346", "subnet-04ae651081b889d07"]
   values = ["subnet-0899f6fb4cc0cefdc", "subnet-052ee447412e34200"]
  }
 }