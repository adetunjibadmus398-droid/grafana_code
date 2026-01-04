#### variables to create QA VPC"

variable "name" {
  description = "Name to be used on all the resources as identifier"
  type        = string
}


variable "cidr" {
  description = "(Optional) The IPv4 CIDR block for the VPC. CIDR can be explicitly set or it can be derived from IPAM using `ipv4_netmask_length` & `ipv4_ipam_pool_id`"
  type        = string
}


variable "azs" {
  description = "A list of availability zones names or ids in the region"
  type        = list(string)
}

variable "private_subnets" {
  description = "A list of private subnets inside the VPC"
  type        = list(string)
}


variable "public_subnets" {
  description = "A list of public subnets inside the VPC"
  type        = list(string)
}

variable "public_subnet_names" {
  description = "Explicit values to use in the Name tag on public subnets. If empty, Name tags are generated"
  type        = list(string)
}


variable "private_subnet_names" {
  description = "Explicit values to use in the Name tag on private subnets. If empty, Name tags are generated"
  type        = list(string)
}

variable "enable_nat_gateway" {
  description = "Should be true if you want to provision NAT Gateways for each of your private networks"
  type        = bool
}

variable "single_nat_gateway" {
  description = "Should be true if you want to provision a single shared NAT Gateway across all of your private networks"
  type        = bool
}


variable "tags" {
  description = "A map of tags to add to all resources"
  type        = map(string)
}

variable "database_subnets" {
  description = "A list of database subnets inside the VPC"
  type        = list(string)
  default     = []
}

variable "database_subnet_names" {
  description = "Explicit values to use in the Name tag on database subnets"
  type        = list(string)
  default     = []
}

variable "create_database_subnet_group" {
  description = "Controls if database subnet group should be created (requires database_subnets)"
  type        = bool
  default     = false
}

variable "dev_vpc_name" {
  description = "Name of the DEV VPC to peer with"
  type        = string
  default     = "dev-vpc"
}

variable "dev_vpc_id" {
  type        = string
  description = "Dev VPC ID (from dev account)"
}

variable "dev_account_id" {
  type        = string
  description = "Dev AWS Account ID"
}

#### variables to create PROD VPC-Peering"


variable "auto_accept" {
  type        = bool
  description = "Automatically accept the peering (both VPCs need to be in the same AWS account)"
}


variable "requestor_allow_remote_vpc_dns_resolution" {
  type        = bool
  description = "Allow requestor VPC to resolve public DNS hostnames to private IP addresses when queried from instances in the acceptor VPC"
}


variable "acceptor_allow_remote_vpc_dns_resolution" {
  type        = bool
  default     = true
  description = "Allow acceptor VPC to resolve public DNS hostnames to private IP addresses when queried from instances in the requestor VPC"
}


variable "create_timeout" {
  type        = string
  description = "VPC peering connection create timeout. For more details, see https://www.terraform.io/docs/configuration/resources.html#operation-timeouts"
}

variable "update_timeout" {
  type        = string
  description = "VPC peering connection update timeout. For more details, see https://www.terraform.io/docs/configuration/resources.html#operation-timeouts"
}

variable "delete_timeout" {
  type        = string
  description = "VPC peering connection delete timeout. For more details, see https://www.terraform.io/docs/configuration/resources.html#operation-timeouts"
}


variable "tag" {
  type = map(string)
}
