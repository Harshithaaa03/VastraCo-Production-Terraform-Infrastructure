# ==============================================================================
# File: modules/automation/outputs.tf
# Description: Outputs for the Automation module.
# ==============================================================================

output "sns_topic_arn" {
  value       = aws_sns_topic.alarms.arn
  description = "The ARN of the SNS Topic for CloudWatch Alarms."
}

output "sqs_queue_arn" {
  value       = aws_sqs_queue.alarms.arn
  description = "The ARN of the SQS Queue receiving SNS alerts."
}

output "lambda_function_name" {
  value       = aws_lambda_function.tagger.function_name
  description = "The name of the Auto-Tagging Lambda function."
}
