resource "aws_iam_role" "failover_lambda" {
  provider = aws.primary
  name     = "${var.project_name}-failover-lambda"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "failover_lambda" {
  provider = aws.primary
  name     = "${var.project_name}-failover-policy"
  role     = aws_iam_role.failover_lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["autoscaling:UpdateAutoScalingGroup", "autoscaling:SetDesiredCapacity"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["rds:FailoverGlobalCluster"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["sns:Publish"]
        Resource = aws_sns_topic.failover_alerts.arn
      }
    ]
  })
}

resource "aws_sns_topic" "failover_alerts" {
  provider = aws.primary
  name     = "${var.project_name}-failover-alerts"
}

resource "aws_cloudwatch_metric_alarm" "primary_unhealthy" {
  provider            = aws.primary
  alarm_name          = "${var.project_name}-primary-unhealthy"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 3
  metric_name         = "HealthyHostCount"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Average"
  threshold           = 1
  alarm_description   = "Primary region has no healthy hosts — potential failover needed"
  alarm_actions       = [aws_sns_topic.failover_alerts.arn]

  dimensions = {
    LoadBalancer = aws_lb.primary.arn_suffix
    TargetGroup  = aws_lb_target_group.primary.arn_suffix
  }
}

resource "aws_cloudwatch_event_rule" "health_check_failure" {
  provider    = aws.primary
  name        = "${var.project_name}-health-check-failure"
  description = "Triggers when Route53 health check fails"

  event_pattern = jsonencode({
    source      = ["aws.route53"]
    detail-type = ["Route 53 Health Check Status Changed"]
    detail = {
      status = ["UNHEALTHY"]
    }
  })
}

resource "aws_cloudwatch_event_target" "notify_on_failure" {
  provider  = aws.primary
  rule      = aws_cloudwatch_event_rule.health_check_failure.name
  target_id = "notify-sns"
  arn       = aws_sns_topic.failover_alerts.arn
}
