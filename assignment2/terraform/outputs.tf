output "web_public_ips" {
  description = "Public IPs of the web servers, for curl and the boot-to-ready timer."
  value       = aws_instance.web[*].public_ip
}

output "web_instance_ids" {
  description = "Instance ids of the web servers"
  value       = aws_instance.web[*].id
}

output "security_group_id" {
  description = "The web security group re-used by the golden-AMI test instance"
  value       = aws_security_group.web.id
}
