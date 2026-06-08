# ==============================================================================
# File: modules/rds/outputs.tf
# Description: Outputs for the RDS database module.
# ==============================================================================

output "db_instance_id" {
  value       = aws_db_instance.this.id
  description = "The RDS instance ID."
}

output "db_address" {
  value       = aws_db_instance.this.address
  description = "The DNS address of the RDS instance."
}

output "db_port" {
  value       = aws_db_instance.this.port
  description = "The port the RDS instance is listening on."
}

output "db_master_secret_arn" {
  value       = aws_secretsmanager_secret.db_master.arn
  description = "ARN of the Secrets Manager secret containing the RDS master credentials."
}
