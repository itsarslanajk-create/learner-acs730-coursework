terraform {
  required_version = ">= 1.10.0"

  #One shared state file in S3, so the workstation and pipeline always see the same servers

  backend "s3" {
    bucket       = "acs730-tfstate-073376610117"
    key          = "assignment2/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
    encrypt      = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.60"
    }
  }
}

provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      Course     = "ACS730"
      Assignment = "assignment2"
    }
  }
}


