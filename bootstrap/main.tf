# ==============================================================================
# File: bootstrap/main.tf
# Description: Configuration for S3 State Bucket and DynamoDB Lock Table.
# Concepts: Data Sources, Locals, Resources, Lifecycle, Count, For_Each,
#           Depends_On, Dynamic Blocks, Conditional Expressions, Workspaces.
# ==============================================================================

# ==============================================================================
# DATA SOURCES
# ==============================================================================

# Concept Demonstrated: data sources
# Fetching the current AWS Account ID dynamically to avoid hardcoding.
data "aws_caller_identity" "current" {}

# Fetching the current region dynamically.
data "aws_region" "current" {}

# Data Source: IAM Policy Document
# Generates a JSON policy document for S3 state read-only access.
data "aws_iam_policy_document" "state_read_only" {
  statement {
    sid    = "AllowStateRead"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:ListBucket"
    ]
    resources = [
      aws_s3_bucket.terraform_state.arn,
      "${aws_s3_bucket.terraform_state.arn}/*"
    ]
  }
}

# ==============================================================================
# LOCAL VARIABLES
# ==============================================================================

# Concept Demonstrated: locals & terraform.workspace
# Best Practice: Construct resource names dynamically using workspace environment names.
locals {
  # Concept Demonstrated: terraform.workspace
  # Dynamic environment name mapping (e.g. dev, prod, default)
  name_prefix = "${lower(var.project)}-${terraform.workspace}"

  # Concept Demonstrated: Data Source Interpolation
  # S3 bucket names must be globally unique. We construct this dynamically
  # using project, workspace, account ID, and region.
  bucket_name = "${local.name_prefix}-state-${data.aws_caller_identity.current.account_id}-${data.aws_region.current.region}"

  # DynamoDB lock table name
  table_name = "${local.name_prefix}-locks"

  # Common tags merged with additional user tags
  common_tags = merge(
    {
      Project     = var.project
      Environment = terraform.workspace
      Owner       = var.owner
      ManagedBy   = "Terraform"
    },
    var.additional_tags
  )
}

# ==============================================================================
# S3 STATE BUCKET & SUB-RESOURCES
# ==============================================================================

# Resource: S3 Bucket
# Why: Stores Terraform state files securely.
resource "aws_s3_bucket" "terraform_state" {
  bucket = local.bucket_name

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-state-bucket"
    }
  )

  # Concept Demonstrated: lifecycle block
  lifecycle {
    # Best Practice: Avoid destroying the S3 State Bucket once it contains critical state.
    prevent_destroy = true
  }
}

# Resource: S3 Versioning
# Why: Preserves, retrieves, and restores historical versions of state files.
resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Resource: S3 Encryption Configuration
# Why: Encrypts state files at rest to protect sensitive infrastructure details.
resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    # Concept Demonstrated: dynamic blocks
    dynamic "apply_server_side_encryption_by_default" {
      for_each = var.enable_bucket_encryption ? [1] : []
      content {
        sse_algorithm = "AES256"
      }
    }
  }
}

# Resource: S3 Public Access Block
# Why: Blocks all public access to the state bucket.
resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true

  # Explicit dependency representation
  depends_on = [
    aws_s3_bucket.terraform_state
  ]
}

# ==============================================================================
# DYNAMODB LOCK TABLE
# ==============================================================================

# Resource: DynamoDB Table
# Why: Maintains distributed state locks to prevent concurrent terraform runs.
resource "aws_dynamodb_table" "terraform_locks" {
  name     = local.table_name
  hash_key = "LockID"

  billing_mode   = var.db_lock_configuration.billing_mode
  read_capacity  = var.db_lock_configuration.billing_mode == "PROVISIONED" ? var.db_lock_configuration.read_capacity : null
  write_capacity = var.db_lock_configuration.billing_mode == "PROVISIONED" ? var.db_lock_configuration.write_capacity : null

  attribute {
    name = "LockID"
    type = "S"
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-lock-table"
    }
  )

  lifecycle {
    ignore_changes = [
      read_capacity,
      write_capacity
    ]
  }
}

# ==============================================================================
# AUTOMATION & OPERATOR POLICIES
# ==============================================================================

# Resource: IAM Policy
# Why: Creates specific user access policies for each specified operator.
resource "aws_iam_policy" "state_read_only" {
  for_each    = var.authorized_operators
  name        = "${local.name_prefix}-state-read-${lower(each.key)}"
  description = "Read-only access to state bucket for operator: ${each.key}"
  policy      = data.aws_iam_policy_document.state_read_only.json

  tags = merge(
    local.common_tags,
    {
      Operator = each.key
    }
  )
}

# Resource: Optional CloudWatch Log Group (Conditional Resource)
# Why: Sends notification if any manual state deletions are attempted.
resource "aws_cloudwatch_log_group" "state_events" {
  count             = terraform.workspace == "prod" ? 1 : 0
  name              = "/aws/s3/${local.bucket_name}-events"
  retention_in_days = var.state_retention_days

  tags = merge(
    local.common_tags,
    {
      Purpose = "StateAuditLogs"
    }
  )
}
