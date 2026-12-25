terraform {
  required_version = "~> 1.17"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }
}

provider "aws" {
  region  = "eu-north-1"
  profile = var.aws_profile

  default_tags {
    tags = {
      Project = "pfa-zero-trust"
    }
  }
}
