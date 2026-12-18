terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }

  backend "s3" {
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true
  }
}
