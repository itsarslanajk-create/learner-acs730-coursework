variable "project" {
  description = "Name prefix for every resource."
  type        = string
  default     = "acs730-fp"
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,23}$", var.project))
    error_message = "project: 3-24 lowercase letters, digits, hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "dev or prod. Used in names and tags so environments never collide."
  type        = string
  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

variable "owner" {
  description = "Seneca username, tagged onto everything."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for this environment's VPC."
  type        = string
  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "vpc_cidr must be a valid IPv4 CIDR, for example 10.51.0.0/16."
  }
}

variable "public_subnets" {
  description = "Public subnets, keyed by a short stable name."
  type = map(object({
    cidr_block = string
    az_index   = number
  }))
}

variable "instance_type" {
  description = "Instance type for the frontend VM."
  type        = string
  default     = "t3.micro"
  validation {
    condition     = contains(["t3.micro", "t3.small"], var.instance_type)
    error_message = "Stay small: t3.micro or t3.small."
  }
}

variable "admin_cidr" {
  description = "The single address allowed to SSH in (the deploy runner), as a /32."
  type        = string
  validation {
    condition     = can(cidrnetmask(var.admin_cidr)) && endswith(var.admin_cidr, "/32")
    error_message = "admin_cidr must be one host, written as a.b.c.d/32."
  }
}

variable "ssh_public_key" {
  description = "Public half of the runner's deploy key. The private half never leaves the runner."
  type        = string
}

variable "api_sg_id" {
  description = "Security group of the workstation that hosts the kind cluster (the API)."
  type        = string
}

variable "api_port" {
  description = "NodePort the API is published on."
  type        = number
  default     = 30080
}

variable "cpu_alarm_threshold" {
  description = "Average CPU percent at which the CPU alarm fires."
  type        = number
  default     = 70
}
