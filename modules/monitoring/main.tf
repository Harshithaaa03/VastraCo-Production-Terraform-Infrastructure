# ==============================================================================
# File: modules/monitoring/main.tf
# Description: CloudWatch Dashboards and Alarms.
# Concepts: CloudWatch, Metrics, Dashboards.
# ==============================================================================

locals {
  name_prefix   = "${lower(var.project)}-${var.environment}"
  alarm_actions = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []
}

# ==============================================================================
# CLOUDWATCH DASHBOARD
# ==============================================================================

resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${local.name_prefix}-dashboard"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", var.frontend_asg_name, { "label" : "Frontend ASG" }],
            ["...", var.backend_a_asg_name, { "label" : "Backend A ASG" }],
            ["...", var.backend_b_asg_name, { "label" : "Backend B ASG" }]
          ]
          view    = "timeSeries"
          stacked = false
          region  = "us-east-1"
          title   = "ASG CPU Utilization"
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/RDS", "DatabaseConnections", "DBInstanceIdentifier", var.rds_db_identifier]
          ]
          view    = "timeSeries"
          stacked = false
          region  = "us-east-1"
          title   = "RDS Database Connections"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 24
        height = 6
        properties = {
          metrics = [
            ["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", "LoadBalancer", var.public_alb_arn_suffix, { "label" : "Public ALB 5XX" }],
            ["...", var.internal_alb_arn_suffix, { "label" : "Internal ALB 5XX" }]
          ]
          view    = "timeSeries"
          stacked = false
          region  = "us-east-1"
          title   = "ALB HTTP 5XX Errors"
        }
      }
    ]
  })
}

# ==============================================================================
# CLOUDWATCH ALARMS
# ==============================================================================

resource "aws_cloudwatch_metric_alarm" "frontend_cpu_high" {
  alarm_name          = "${local.name_prefix}-frontend-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "120"
  statistic           = "Average"
  threshold           = "80"
  alarm_description   = "This metric monitors frontend ASG CPU utilization"
  alarm_actions       = local.alarm_actions

  dimensions = {
    AutoScalingGroupName = var.frontend_asg_name
  }

  tags = merge(var.common_tags, { Name = "${local.name_prefix}-frontend-cpu-alarm" })
}

resource "aws_cloudwatch_metric_alarm" "public_alb_5xx" {
  alarm_name          = "${local.name_prefix}-public-alb-5xx"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "1"
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = "60"
  statistic           = "Sum"
  threshold           = "10"
  alarm_description   = "This metric monitors 5XX errors on the Public ALB"
  alarm_actions       = local.alarm_actions

  dimensions = {
    LoadBalancer = var.public_alb_arn_suffix
  }

  tags = merge(var.common_tags, { Name = "${local.name_prefix}-public-alb-5xx-alarm" })
}

resource "aws_cloudwatch_metric_alarm" "rds_connections_high" {
  alarm_name          = "${local.name_prefix}-rds-connections-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "1"
  metric_name         = "DatabaseConnections"
  namespace           = "AWS/RDS"
  period              = "60"
  statistic           = "Average"
  threshold           = "100"
  alarm_description   = "This metric monitors RDS DB connections"
  alarm_actions       = local.alarm_actions

  dimensions = {
    DBInstanceIdentifier = var.rds_db_identifier
  }

  tags = merge(var.common_tags, { Name = "${local.name_prefix}-rds-connections-alarm" })
}
