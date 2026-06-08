# ==============================================================================
# File: modules/iam/main.tf
# Description: IAM Roles, Instance Profiles, and Policies.
# Concepts: Data Sources (aws_iam_policy_document), for_each, depends_on,
#           jsonencode, Least Privilege.
# ==============================================================================

locals {
  name_prefix = "${lower(var.project)}-${var.environment}"
}

# ==============================================================================
# EC2 IAM ROLE & INSTANCE PROFILE
# ==============================================================================

# Data Source: Assume Role Policy Document
# Concept Demonstrated: aws_iam_policy_document data source
# Why: Generates validated JSON policy. Safer than hand-writing JSON strings.
data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    sid     = "EC2AssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

# Resource: IAM Role for EC2
# Why: EC2 instances need an IAM role to access Secrets Manager, SSM,
#      and CloudWatch without embedding long-term credentials.
# Concept Demonstrated: Resource referencing data source
resource "aws_iam_role" "ec2_role" {
  name               = "${local.name_prefix}-ec2-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-ec2-role"
    }
  )
}

# Resource: IAM Instance Profile
# Why: EC2 instances cannot directly use IAM roles. An instance profile is
#      the container that passes the role to the EC2 instance at launch.
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "${local.name_prefix}-ec2-profile"
  role = aws_iam_role.ec2_role.name

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-ec2-profile"
    }
  )
}

# ---------------------------------------------------------------------------
# EC2 Inline Policies — Least Privilege
# ---------------------------------------------------------------------------

# Policy: Secrets Manager Read Access
# Why: EC2 instances must read DB credentials and JWT secret at boot time.
# Concept Demonstrated: Least Privilege — only GetSecretValue on specific ARNs.
resource "aws_iam_role_policy" "ec2_secrets_access" {
  name = "${local.name_prefix}-ec2-secrets-policy"
  role = aws_iam_role.ec2_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "SecretsManagerRead"
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = var.secrets_arns
      },
      {
        Sid    = "KMSDecrypt"
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:DescribeKey"
        ]
        Resource = var.kms_key_arns
      }
    ]
  })
}

# Policy: SSM Session Manager Access
# Why: Enables SSH-less access to private EC2 instances via AWS Systems Manager.
# Concept Demonstrated: AWS Managed Policy attachment
resource "aws_iam_role_policy_attachment" "ec2_ssm" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Policy: CloudWatch Agent Access
# Why: EC2 instances push metrics and logs to CloudWatch for monitoring.
resource "aws_iam_role_policy_attachment" "ec2_cloudwatch" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

# ==============================================================================
# LAMBDA IAM ROLE
# ==============================================================================

# Data Source: Lambda Assume Role Policy
data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    sid     = "LambdaAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

# Resource: IAM Role for Lambda (Tag Enforcer)
# Why: Lambda function needs permissions to read/write EC2 tags and log to CloudWatch.
# Concept Demonstrated: Separate role per service (principle of least privilege)
resource "aws_iam_role" "lambda_role" {
  name               = "${local.name_prefix}-lambda-tag-enforcer-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-lambda-tag-enforcer-role"
    }
  )
}

# Policy: Lambda Tag Enforcement Permissions
# Why: Lambda must describe instances, create tags, and write CloudWatch logs.
# Concept Demonstrated: Least privilege with condition keys
resource "aws_iam_role_policy" "lambda_tag_enforcer" {
  name = "${local.name_prefix}-lambda-tag-policy"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EC2TagManagement"
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeTags",
          "ec2:CreateTags"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = var.environment == "prod" ? "us-east-1" : "us-east-1"
          }
        }
      },
      {
        Sid    = "CloudWatchLogs"
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}
