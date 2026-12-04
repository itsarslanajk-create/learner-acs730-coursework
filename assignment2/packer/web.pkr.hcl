packer {
  required_plugins {
    amazon = {
      source  = "github.com/hashicorp/amazon"
      version = "~> 1.3"
    }
    ansible = {
      source  = "github.com/hashicorp/ansible"
      version = "~> 1.1"
    }
  }
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

locals {
  stamp = formatdate("YYYYMMDD-hhmmss", timestamp())
}

source "amazon-ebs" "web" {
  region        = var.aws_region
  instance_type = var.instance_type
  ssh_username  = "ec2-user"
  ami_name      = "a2-golden-web-${local.stamp}"

  # Packer's temporary port-22 rule allows only this workstation's IP,
  # never 0.0.0.0/0. Its key pair is generated per build and deleted after.
  temporary_security_group_source_public_ip = true

  source_ami_filter {
    filters = {
      name                = "al2023-ami-2023.*-kernel-6.1-x86_64"
      virtualization-type = "hvm"
      root-device-type    = "ebs"
    }
    owners      = ["amazon"]
    most_recent = true
  }

  tags = {
    Name       = "a2-golden-web-${local.stamp}"
    Course     = "ACS730"
    Assignment = "assignment2"
  }
  snapshot_tags = {
    Assignment = "assignment2"
  }
}

build {
  name    = "golden-web"
  sources = ["source.amazon-ebs.web"]

  # The SAME role as the converge path; only build_tag is overridden.
  provisioner "ansible" {
    playbook_file    = "${path.root}/../ansible/site.yml"
    user             = "ec2-user"
    use_proxy        = false
    ansible_env_vars = ["ANSIBLE_HOST_KEY_CHECKING=False", "ANSIBLE_ROLES_PATH=${path.root}/../ansible/roles"]
    extra_arguments  = ["--scp-extra-args", "'-O'", "--extra-vars", "build_tag=golden-ami"]
  }

  provisioner "file" {
    source      = "${path.root}/files/index.html"
    destination = "/tmp/baked.html"
  }

  provisioner "shell" {
    inline = ["sudo install -o acs730web -g acs730web -m 0644 /tmp/baked.html /opt/acs730-web/baked.html"]
  }

  post-processor "manifest" {
    output = "packer-manifest.json"
  }
}
