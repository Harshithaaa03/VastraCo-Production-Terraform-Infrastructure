# ==============================================================================
# File: modules/alb/main.tf
# Description: Public & Internal ALBs, Target Groups, Listeners, Path-based Rules,
#              and Auto Scaling attachments.
# Concepts: Application Load Balancers, Target Groups, Listener Rules,
#           Path-based routing, Auto Scaling attachments.
# ==============================================================================

locals {
  name_prefix = "${lower(var.project)}-${var.environment}"
}

# ==============================================================================
# APPLICATION LOAD BALANCERS
# ==============================================================================

# Resource: Public ALB
# Why: Routes internet-facing user traffic to the public frontend instances.
resource "aws_lb" "public" {
  name               = "${local.name_prefix}-public-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.public_alb_sg_id]
  subnets            = var.public_subnet_ids

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-public-alb"
    }
  )
}

# Resource: Internal ALB
# Why: Routes internal traffic from frontend Nginx to backend microservices.
resource "aws_lb" "internal" {
  name               = "${local.name_prefix}-internal-alb"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [var.internal_alb_sg_id]
  subnets            = var.private_app_subnet_ids

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-internal-alb"
    }
  )
}

# ==============================================================================
# TARGET GROUPS
# ==============================================================================

# Resource: Frontend Target Group
# Why: Groups public frontend instances running Nginx.
resource "aws_lb_target_group" "frontend" {
  name     = "${local.name_prefix}-frontend-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    port                = "traffic-port"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 3
    unhealthy_threshold = 3
    matcher             = "200"
  }

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-frontend-tg"
    }
  )
}

# Resource: User Service Target Group
# Why: Groups backend instances processing /api/auth requests on port 3001.
resource "aws_lb_target_group" "user" {
  name     = "${local.name_prefix}-user-tg"
  port     = 3001
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    path                = "/" # Microservice root/index serves as health endpoint
    protocol            = "HTTP"
    port                = "3001"
    interval            = 15
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
    matcher             = "200-399"
  }

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-user-tg"
    }
  )
}

# Resource: Product Service Target Group
# Why: Groups backend instances processing /api/products requests on port 3002.
resource "aws_lb_target_group" "product" {
  name     = "${local.name_prefix}-product-tg"
  port     = 3002
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    port                = "3002"
    interval            = 15
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
    matcher             = "200-399"
  }

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-product-tg"
    }
  )
}

# Resource: Order Service Target Group
# Why: Groups backend instances processing /api/orders requests on port 3003.
resource "aws_lb_target_group" "order" {
  name     = "${local.name_prefix}-order-tg"
  port     = 3003
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    port                = "3003"
    interval            = 15
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
    matcher             = "200-399"
  }

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-order-tg"
    }
  )
}

# ==============================================================================
# LISTENERS
# ==============================================================================

# Resource: Public ALB Listener
# Why: Accepts incoming internet traffic on port 80 and forwards to Frontend.
resource "aws_lb_listener" "public_http" {
  load_balancer_arn = aws_lb.public.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.frontend.arn
  }
}

# Resource: Internal ALB Listener
# Why: Accepts internal Nginx proxy traffic on port 80 and forwards to rules.
resource "aws_lb_listener" "internal_http" {
  load_balancer_arn = aws_lb.internal.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "fixed-response"

    fixed_response {
      content_type = "text/plain"
      message_body = "Resource not found (Internal ALB default action)"
      status_code  = "404"
    }
  }
}

# ==============================================================================
# LISTENER RULES (PATH BASED ROUTING)
# ==============================================================================

# Rule: /api/auth/* -> User Service Target Group
resource "aws_lb_listener_rule" "user" {
  listener_arn = aws_lb_listener.internal_http.arn
  priority     = 10

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.user.arn
  }

  condition {
    path_pattern {
      values = ["/api/auth/*"]
    }
  }
}

# Rule: /api/products/* -> Product Service Target Group
resource "aws_lb_listener_rule" "product" {
  listener_arn = aws_lb_listener.internal_http.arn
  priority     = 20

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.product.arn
  }

  condition {
    path_pattern {
      values = ["/api/products/*"]
    }
  }
}

# Rule: /api/orders/* -> Order Service Target Group
resource "aws_lb_listener_rule" "order" {
  listener_arn = aws_lb_listener.internal_http.arn
  priority     = 30

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.order.arn
  }

  condition {
    path_pattern {
      values = ["/api/orders/*"]
    }
  }
}

