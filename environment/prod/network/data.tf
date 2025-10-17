data "aws_vpc" "prod" {
  filter {
    name   = "tag:Name"
    values = ["prod-vpc"]
  }
}


data "aws_route_table" "public" {
  subnet_id = element(module.vpc.public_subnets, 0)
}


data "aws_route_table" "private" {
  subnet_id = element(module.vpc.private_subnets, 0)
}