variable "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  type        = string
}

variable "public_subnets" {
  description = "CIDR blocks of the public subnets"
  type        = list(string)
}

variable "private_subnets" {
  description = "CIDR blocks of the private subnets"
  type        = list(string)
}

variable "availability_zones" {
  description = "Availability zones for the subnets"
  type        = list(string)
}

variable "vpc_name" {
  description = "Name of the VPC, used as a prefix for its resources"
  type        = string
}
