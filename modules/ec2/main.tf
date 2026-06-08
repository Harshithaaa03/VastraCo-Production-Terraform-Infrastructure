# ==============================================================================
# File: modules/ec2/main.tf
# Description: Launch Templates and Auto Scaling Groups for Frontend & Backend.
# Concepts: Data Sources, Templatefile, Launch Templates, Auto Scaling Groups,
#           Dynamic Blocks, Lifecycle (replace_triggered_by), tag propagation.
# ==============================================================================

locals {
  name_prefix = "${lower(var.project)}-${var.environment}"
}

# ==============================================================================
# DATA SOURCES
# ==============================================================================

# Data Source: Get current region name for user-data Secrets Manager API calls
data "aws_region" "current" {}

# Data Source: Query the latest Amazon Linux 2023 Minimal AMI (standard for microservices)
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-kernel-6.1-x86_64"]
  }
}

# ==============================================================================
# LAUNCH TEMPLATE: FRONTEND LAYER
# ==============================================================================

# Resource: Frontend Launch Template
# Why: Defines configuration for frontend EC2 instances (AMI, SG, User Data, IAM).
# Concept Demonstrated: templatefile nesting, Base64 encoding.
resource "aws_launch_template" "frontend" {
  name_prefix   = "${local.name_prefix}-frontend-lt-"
  image_id      = data.aws_ami.al2023.id
  instance_type = var.frontend_instance_type

  iam_instance_profile {
    name = var.instance_profile_name
  }

  network_interfaces {
    associate_public_ip_address = true
    security_groups             = [var.frontend_sg_id]
  }

  # Concept Demonstrated: Dynamic Nginx config injection via nested templatefile()
  # Why: Injects the Internal ALB DNS (when provisioned) dynamically into the
  #      Nginx configuration, and then embeds that into the User Data script.
  user_data = base64encode(templatefile("${path.module}/user_data/frontend.sh.tpl", {
    nginx_config = templatefile("${path.module}/user_data/nginx.conf.tpl", {
      internal_alb_dns = var.internal_alb_dns
    })
  }))

  # Concept Demonstrated: metadata_options enforcing IMDSv2
  # Best Practice: Enforce Session-based Instance Metadata Service (IMDSv2) for security.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  tag_specifications {
    resource_type = "instance"
    tags = merge(
      var.common_tags,
      {
        Name = "${local.name_prefix}-frontend"
      }
    )
  }

  # Concept Demonstrated: lifecycle create_before_destroy
  # Why: Ensures the new launch template is created before replacing old one to prevent outages.
  lifecycle {
    create_before_destroy = true
  }
}

# ==============================================================================
# LAUNCH TEMPLATE: BACKEND LAYER
# ==============================================================================

# Resource: Backend A Launch Template
# Why: Defines configuration for backend EC2 instances running User and Product microservices.
# Concept Demonstrated: templatefile passing sensitive Secrets ARNs.
resource "aws_launch_template" "backend_a" {
  name_prefix   = "${local.name_prefix}-backend-a-lt-"
  image_id      = data.aws_ami.al2023.id
  instance_type = var.backend_instance_type

  iam_instance_profile {
    name = var.instance_profile_name
  }

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [var.backend_sg_id]
  }

  # Concept Demonstrated: Passing multiple Secrets Manager ARNs + Database Endpoint into template
  user_data = base64encode(templatefile("${path.module}/user_data/backend_a.sh.tpl", {
    aws_region            = data.aws_region.current.region
    user_db_secret_arn    = var.user_db_secret_arn
    product_db_secret_arn = var.product_db_secret_arn
    jwt_secret_arn        = var.jwt_secret_arn
    db_host               = var.db_host
  }))

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  tag_specifications {
    resource_type = "instance"
    tags = merge(
      var.common_tags,
      {
        Name = "${local.name_prefix}-backend-a"
      }
    )
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Resource: Backend B Launch Template
# Why: Defines configuration for backend EC2 instances running Order microservices.
resource "aws_launch_template" "backend_b" {
  name_prefix   = "${local.name_prefix}-backend-b-lt-"
  image_id      = data.aws_ami.al2023.id
  instance_type = var.backend_instance_type

  iam_instance_profile {
    name = var.instance_profile_name
  }

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [var.backend_sg_id]
  }

  user_data = base64encode(templatefile("${path.module}/user_data/backend_b.sh.tpl", {
    aws_region          = data.aws_region.current.region
    order_db_secret_arn = var.order_db_secret_arn
    jwt_secret_arn      = var.jwt_secret_arn
    db_host             = var.db_host
  }))

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  tag_specifications {
    resource_type = "instance"
    tags = merge(
      var.common_tags,
      {
        Name = "${local.name_prefix}-backend-b"
      }
    )
  }

  lifecycle {
    create_before_destroy = true
  }
}

# ==============================================================================
# AUTO SCALING GROUPS
# ==============================================================================

# Resource: Frontend Auto Scaling Group
# Why: Manages high-availability scaling of public frontend servers.
# Concept Demonstrated: Dynamic tag blocks, subnet distribution.
resource "aws_autoscaling_group" "frontend" {
  name_prefix         = "${local.name_prefix}-frontend-asg-"
  vpc_zone_identifier = var.public_subnet_ids
  target_group_arns   = [var.frontend_tg_arn]

  min_size         = var.frontend_min_size
  max_size         = var.frontend_max_size
  desired_capacity = var.frontend_desired_capacity

  launch_template {
    id      = aws_launch_template.frontend.id
    version = "$Latest"
  }

  health_check_type         = "EC2"
  health_check_grace_period = 300
  force_delete              = true

  # Concept Demonstrated: Dynamic Block inside resource
  # Why: Iterates over the key-value tagging map to inject standard metadata
  #      and Name tags automatically onto instances launched by ASG.
  dynamic "tag" {
    for_each = merge(
      var.common_tags,
      {
        Name = "${local.name_prefix}-frontend-instance"
      }
    )
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Resource: Backend A Auto Scaling Group
# Why: Manages private backend instances running User and Product services.
resource "aws_autoscaling_group" "backend_a" {
  name_prefix         = "${local.name_prefix}-backend-a-asg-"
  vpc_zone_identifier = var.private_app_subnet_ids
  target_group_arns   = [var.user_tg_arn, var.product_tg_arn]

  min_size         = var.backend_min_size
  max_size         = var.backend_max_size
  desired_capacity = var.backend_desired_capacity

  launch_template {
    id      = aws_launch_template.backend_a.id
    version = "$Latest"
  }

  health_check_type         = "EC2"
  health_check_grace_period = 300
  force_delete              = true

  dynamic "tag" {
    for_each = merge(
      var.common_tags,
      {
        Name = "${local.name_prefix}-backend-a-instance"
      }
    )
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Resource: Backend B Auto Scaling Group
# Why: Manages private backend instances running Order service.
resource "aws_autoscaling_group" "backend_b" {
  name_prefix         = "${local.name_prefix}-backend-b-asg-"
  vpc_zone_identifier = var.private_app_subnet_ids
  target_group_arns   = [var.order_tg_arn]

  min_size         = var.backend_min_size
  max_size         = var.backend_max_size
  desired_capacity = var.backend_desired_capacity

  launch_template {
    id      = aws_launch_template.backend_b.id
    version = "$Latest"
  }

  health_check_type         = "EC2"
  health_check_grace_period = 300
  force_delete              = true

  dynamic "tag" {
    for_each = merge(
      var.common_tags,
      {
        Name = "${local.name_prefix}-backend-b-instance"
      }
    )
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}
