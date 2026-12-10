# Root module inputs. Copy terraform.tfvars.example to terraform.tfvars (git-ignored) and fill it in.

variable "aws_region" {
  type        = string
  description = "AWS region. The default AMI below only exists in ap-south-1; change both together."
  default     = "ap-south-1"
}

variable "vpc_id" {
  type        = string
  description = "The ID of the VPC where resources will be created"
}

variable "subnet_id" {
  type        = string
  description = "The ID of a public subnet to launch the instances into"
}

variable "key_name" {
  type        = string
  description = "Name of an existing EC2 key pair"
}

variable "private_key_path" {
  type        = string
  description = "Local path to the private key for that key pair (written into inventory.ini)"
  sensitive   = true
}

variable "ami" {
  type        = string
  description = "Ubuntu 24.04 (noble) AMI ID; the Docker role adds the noble apt repository"
  default     = "ami-02d26659fd82cf299"
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type for both servers"
  default     = "t2.micro"
}

# Why no default: SSH used to be open to the whole internet. Callers must name their own IP range.
variable "admin_cidr_blocks" {
  type        = list(string)
  description = "CIDR blocks allowed to SSH in, for example [\"203.0.113.10/32\"] (your public IP)"

  validation {
    condition     = length(var.admin_cidr_blocks) > 0 && !contains(var.admin_cidr_blocks, "0.0.0.0/0")
    error_message = "admin_cidr_blocks must list at least one range and must not contain 0.0.0.0/0."
  }
}

variable "http_cidr_blocks" {
  type        = list(string)
  description = "CIDR blocks allowed to reach the app on port 80"
  default     = ["0.0.0.0/0"]
}

variable "nagios_ui_cidr_blocks" {
  type        = list(string)
  description = "CIDR blocks allowed to reach the Nagios web UI on port 80; restrict to your own IP"
  default     = ["0.0.0.0/0"]
}
