terraform {
  required_version = ">= 1.10.0"

  # Same bucket as Assignment 1, one key per environment: states never collide.
  backend "s3" {
    bucket       = "acs730-tfstate-073376610117"
    key          = "final-project/prod/terraform.tfstate"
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
      Course      = "ACS730"
      Assignment  = "final-project"
      Environment = "prod"
    }
  }
}

# Values the pipeline discovers at run time on the self-hosted runner.
variable "admin_cidr" {
  type = string
}

variable "ssh_public_key" {
  type = string
}

variable "api_sg_id" {
  type = string
}

# Same module, environment-specific values.
module "web" {
  source = "../modules/web"

  environment    = "prod"
  owner          = "aahmed441"
  instance_type  = "t3.small"
  vpc_cidr       = "10.52.0.0/16"
  admin_cidr     = var.admin_cidr
  ssh_public_key = var.ssh_public_key
  api_sg_id      = var.api_sg_id

  public_subnets = {
    a = { cidr_block = "10.52.1.0/24", az_index = 0 }
    b = { cidr_block = "10.52.2.0/24", az_index = 1 }
  }
}

output "instance_id" { value = module.web.instance_id }
output "web_public_ip" { value = module.web.web_public_ip }
output "web_url" { value = module.web.web_url }
output "alarm_names" { value = module.web.alarm_names }
