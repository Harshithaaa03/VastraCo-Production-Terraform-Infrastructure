# ==============================================================================
# File: modules/rds/main.tf
# Description: Creates the consolidated PostgreSQL RDS instance.
# Concepts: RDS Subnet Group, db_instance.
# ==============================================================================

locals {
  name_prefix = "${lower(var.project)}-${var.environment}"
}

# ==============================================================================
# DB SUBNET GROUP
# ==============================================================================

# Concept Demonstrated: Private Subnet placement for Databases
# Why: RDS should never be public. It is placed in isolated private subnets
#      accessible only by the backend security group.
resource "aws_db_subnet_group" "this" {
  name       = "${local.name_prefix}-rds-subnet-group"
  subnet_ids = var.private_db_subnet_ids

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-rds-subnet-group"
    }
  )
}

# ==============================================================================
# RANDOM PASSWORD FOR MASTER USER
# ==============================================================================

resource "random_password" "master" {
  length           = 16
  special          = true
  override_special = "_!%^"
}

# Store the master password in Secrets Manager
resource "aws_secretsmanager_secret" "db_master" {
  name        = "${local.name_prefix}-db-master-secret"
  description = "Master password for the consolidated RDS instance."

  tags = merge(var.common_tags, { Name = "${local.name_prefix}-db-master-secret" })
}

resource "aws_secretsmanager_secret_version" "db_master" {
  secret_id = aws_secretsmanager_secret.db_master.id
  secret_string = jsonencode({
    username = var.master_username
    password = random_password.master.result
    host     = aws_db_instance.this.address
    port     = aws_db_instance.this.port
  })
}

# ==============================================================================
# RDS INSTANCE (POSTGRESQL)
# ==============================================================================

# Concept Demonstrated: Single instance serving multiple microservices
# Why: To save costs and simplify management, a single Postgres instance
#      hosts users_db, products_db, and orders_db.
resource "aws_db_instance" "this" {
  identifier = "${local.name_prefix}-shared-pg"

  engine            = "postgres"
  engine_version    = "15.7"
  instance_class    = var.instance_class
  allocated_storage = var.allocated_storage
  storage_type      = "gp3"

  db_name  = "vastraco_shared" # Initial database
  username = var.master_username
  password = random_password.master.result

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.db_sg_id]

  skip_final_snapshot = true
  publicly_accessible = false
  multi_az            = false # Set to true for production

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-shared-pg"
    }
  )
}
