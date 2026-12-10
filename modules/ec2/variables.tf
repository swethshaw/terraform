# Inputs for the EC2 module. Network access is passed in by the caller; nothing defaults to SSH open to the world.
variable "instance_name" {
  description = "Name of the EC2 instance"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID for the instance"
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID for the instance"
  type        = string
}

variable "key_name" {
  description = "Name of the key pair to use for the instance"
  type        = string
}

variable "ami" {
  description = "AMI for the instance"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t2.micro"
}

variable "ssh_cidr_blocks" {
  description = "CIDR blocks allowed to reach SSH (22)"
  type        = list(string)
}

variable "http_cidr_blocks" {
  description = "CIDR blocks allowed to reach HTTP (80)"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "icmp_cidr_blocks" {
  description = "CIDR blocks allowed to send ICMP (ping); empty disables the rule"
  type        = list(string)
  default     = []
}
