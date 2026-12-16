data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  name = "${var.project}-${var.environment}"

  public_subnets = {
    for key, cfg in var.public_subnets : key => {
      cidr_block        = cfg.cidr_block
      availability_zone = data.aws_availability_zones.available.names[cfg.az_index]
    }
  }

  common_tags = {
    Managed     = "terraform"
    Project     = "final-project"
    Environment = var.environment
    Owner       = var.owner
  }
}

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, { Name = "${local.name}-vpc" })
}

resource "aws_subnet" "public" {
  for_each = local.public_subnets

  vpc_id            = aws_vpc.main.id
  cidr_block        = each.value.cidr_block
  availability_zone = each.value.availability_zone
  # Accepted risk: this is the public web tier. The frontend must be reachable
  # from the internet, and a NAT gateway plus load balancer would cost more per
  # day than this whole project. Author: Arslan Ahmed. Date: 2026-12-15.
  # tfsec:ignore:aws-ec2-no-public-ip-subnet
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, { Name = "${local.name}-public-${each.key}" })
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = merge(local.common_tags, { Name = "${local.name}-igw" })
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = merge(local.common_tags, { Name = "${local.name}-public-rt" })
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "web" {
  name        = "${local.name}-web"
  description = "Frontend VM: public HTTP, SSH from the deploy runner only"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP from anywhere: this is the public frontend"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    # Accepted risk: port 80 is the product. Only HTTP is public; SSH is
    # limited to one /32 below. Author: Arslan Ahmed. Date: 2026-12-15.
    # tfsec:ignore:aws-ec2-no-public-ingress-sgr
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH from the deploy runner only"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  egress {
    description = "Outbound for package installs and calls to the API"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    # Accepted risk: dnf mirrors and the API's public address both change, so
    # they cannot be pinned to fixed CIDRs. Author: Arslan Ahmed. Date: 2026-12-15.
    # tfsec:ignore:aws-ec2-no-public-egress-sgr
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "${local.name}-web-sg" })
}

# The two services talk across the internet: the frontend VM calls the API's
# NodePort on the workstation. Only this VM's address may reach that port,
# and the rule is created and destroyed with the environment.
resource "aws_vpc_security_group_ingress_rule" "api_from_frontend" {
  security_group_id = var.api_sg_id
  description       = "${local.name} frontend to the API NodePort"
  ip_protocol       = "tcp"
  from_port         = var.api_port
  to_port           = var.api_port
  cidr_ipv4         = "${aws_instance.web.public_ip}/32"

  tags = merge(local.common_tags, { Name = "${local.name}-api-from-frontend" })
}
