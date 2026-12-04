variable "instance_count" {
  description = "How many web servers. Two proves the dynamic inventory finds hosts by tag."
  type        = number
  default     = 2
}

variable "ssh_key_name" {
  description = "Name of the per-run key pair: a2-gha-<run id> for the pipeline and a2-ws-<time> for the workstation."
  type        = string

  validation {
    condition     = startswith(var.ssh_key_name, "a2-gha-") || startswith(var.ssh_key_name, "a2-ws-")
    error_message = "ssh_key_name must start with a2-gha- (pipeline) or a2-ws- (workstation)."
  }
}

variable "ssh_cidr" {
  description = "The single address allowed to SSH in, as a /32: the runner's or the workstation's public IP."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.ssh_cidr)) && endswith(var.ssh_cidr, "/32")
    error_message = "ssh_cidr must be one IPv4 address as a /32, never a range like 0.0.0.0/0"
  }
}
