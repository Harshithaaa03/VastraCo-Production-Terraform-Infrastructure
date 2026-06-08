# ==============================================================================
# File: modules/automation/main.tf
# Description: Infrastructure Automation and Alerting.
# Concepts: EventBridge, Lambda, SNS, SQS, IAM Roles, Archive Provider.
# ==============================================================================

locals {
  name_prefix = "${lower(var.project)}-${var.environment}"
}

# ==============================================================================
# SNS TOPIC & SUBSCRIPTIONS
# ==============================================================================

resource "aws_sns_topic" "alarms" {
  name = "${local.name_prefix}-alarms-topic"
  tags = var.common_tags
}

# Allow CloudWatch to publish to this SNS topic
resource "aws_sns_topic_policy" "alarms" {
  arn = aws_sns_topic.alarms.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCloudWatchAlarms"
        Effect    = "Allow"
        Principal = { Service = "cloudwatch.amazonaws.com" }
        Action    = "sns:Publish"
        Resource  = aws_sns_topic.alarms.arn
      }
    ]
  })
}

# SQS Queue for programmatic alert processing
resource "aws_sqs_queue" "alarms" {
  name = "${local.name_prefix}-alarms-queue"
  tags = var.common_tags
}

# Allow SNS to write to the SQS queue
resource "aws_sqs_queue_policy" "alarms" {
  queue_url = aws_sqs_queue.alarms.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowSNSPublish"
        Effect    = "Allow"
        Principal = { Service = "sns.amazonaws.com" }
        Action    = "sqs:SendMessage"
        Resource  = aws_sqs_queue.alarms.arn
        Condition = {
          ArnEquals = {
            "aws:SourceArn" = aws_sns_topic.alarms.arn
          }
        }
      }
    ]
  })
}

# Subscription: SNS -> SQS
resource "aws_sns_topic_subscription" "sqs" {
  topic_arn = aws_sns_topic.alarms.arn
  protocol  = "sqs"
  endpoint  = aws_sqs_queue.alarms.arn
}

# Subscription: SNS -> Email
resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alarms.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# ==============================================================================
# EVENTBRIDGE & LAMBDA: EC2 AUTO-TAGGING
# ==============================================================================

# 1. Archive the python code
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/src/tag_lambda.py"
  output_path = "${path.module}/tag_lambda.zip"
}

# 2. IAM Role for Lambda
resource "aws_iam_role" "lambda_exec" {
  name = "${local.name_prefix}-lambda-tagger-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })

  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy" "lambda_ec2_tags" {
  name = "${local.name_prefix}-lambda-ec2-tag-policy"
  role = aws_iam_role.lambda_exec.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ec2:CreateTags", "ec2:DescribeInstances"]
        Resource = "*"
      }
    ]
  })
}

# 3. Lambda Function
resource "aws_lambda_function" "tagger" {
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  function_name    = "${local.name_prefix}-auto-tagger"
  role             = aws_iam_role.lambda_exec.arn
  handler          = "tag_lambda.lambda_handler"
  runtime          = "python3.9"

  environment {
    variables = {
      TAG_PROJECT     = var.project
      TAG_ENVIRONMENT = var.environment
      TAG_OWNER       = "Harshitha"
      TAG_MANAGED_BY  = "Terraform"
    }
  }

  tags = var.common_tags
}

# 4. EventBridge Rule (Trigger on EC2 instance running)
resource "aws_cloudwatch_event_rule" "ec2_running" {
  name        = "${local.name_prefix}-ec2-running"
  description = "Trigger when an EC2 instance enters running state"

  event_pattern = jsonencode({
    source        = ["aws.ec2"]
    "detail-type" = ["EC2 Instance State-change Notification"]
    detail = {
      state = ["running"]
    }
  })

  tags = var.common_tags
}

# 5. EventBridge Target (Invoke Lambda)
resource "aws_cloudwatch_event_target" "lambda_target" {
  rule      = aws_cloudwatch_event_rule.ec2_running.name
  target_id = "AutoTagLambda"
  arn       = aws_lambda_function.tagger.arn
}

# 6. Allow EventBridge to invoke Lambda
resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.tagger.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.ec2_running.arn
}
