output "vpc_id" {
  value = aws_vpc.main.id
}

output "instance_id" {
  value = aws_instance.web.id
}

output "web_public_ip" {
  value = aws_instance.web.public_ip
}

output "web_url" {
  value = "http://${aws_instance.web.public_ip}/"
}

output "alarm_names" {
  value = [
    aws_cloudwatch_metric_alarm.frontend_status_check.alarm_name,
    aws_cloudwatch_metric_alarm.frontend_cpu_high.alarm_name,
  ]
}
