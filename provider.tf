# AWS provider and version constraints. Credentials come from the standard AWS chain (environment,
# ~/.aws profile or SSO), never from this repository.
provider "aws" {
  region = var.aws_region
}

terraform {
  required_version = ">= 1.12.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.18.0"
    }
  }
}
