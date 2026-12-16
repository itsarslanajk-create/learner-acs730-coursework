# Health signal: EC2 publishes StatusCheckFailed every minute even with basic
# monitoring, so a 60-second period always has data. (CPUUtilization arrives
# only every 5 minutes; a 60-second period on it would sit in INSUFFICIENT_DATA.)
resource "aws_cloudwatch_metric_alarm" "frontend_status_check" {
  alarm_name          = "${local.name}-frontend-status-check"
  alarm_description   = "The ${var.environment} frontend VM failed an EC2 status check"
  namespace           = "AWS/EC2"
  metric_name         = "StatusCheckFailed"
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 2
  threshold           = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "breaching"

  dimensions = {
    InstanceId = aws_instance.web.id
  }

  tags = merge(local.common_tags, { Name = "${local.name}-frontend-status-check" })
}

resource "aws_cloudwatch_metric_alarm" "frontend_cpu_high" {
  alarm_name          = "${local.name}-frontend-cpu-high"
  alarm_description   = "Average CPU of the ${var.environment} frontend above ${var.cpu_alarm_threshold}%"
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 1
  threshold           = var.cpu_alarm_threshold
  comparison_operator = "GreaterThanThreshold"

  dimensions = {
    InstanceId = aws_instance.web.id
  }

  tags = merge(local.common_tags, { Name = "${local.name}-frontend-cpu-high" })
}
