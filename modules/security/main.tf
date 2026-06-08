# ==============================================================================
# File: modules/security/main.tf
# Description: Security Groups for ALBs, EC2 layers, and RDS.
# Concepts: Dynamic Blocks, for_each, Locals with maps, lifecycle.
# ==============================================================================

locals {
  name_prefix = "${lower(var.project)}-${var.environment}"

  # Concept Demonstrated: Local map for dynamic block iteration
  # Why: Defines all security group ingress rules as structured data,
  #      enabling dynamic block generation instead of repetitive resource blocks.
  public_alb_ingress_rules = [
    {
      description = "HTTP from anywhere"
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    },
    {
      description = "HTTPS from anywhere"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  ]

  backend_service_ports = [
    {
      description = "User Service"
      port        = 3001
    },
    {
      description = "Product Service"
      port        = 3002
    },
    {
      description = "Order Service"
      port        = 3003
    }
  ]
}

# ==============================================================================
# PUBLIC ALB SECURITY GROUP
# ==============================================================================

# Resource: Security Group for Public ALB
# Why: The public-facing ALB must accept HTTP/HTTPS from the internet.
# Concept Demonstrated: Dynamic blocks for ingress rules
resource "aws_security_group" "public_alb" {
  name        = "${local.name_prefix}-public-alb-sg"
  description = "Security group for the public-facing Application Load Balancer"
  vpc_id      = var.vpc_id

  # Concept Demonstrated: dynamic block
  # Why: Generates multiple ingress blocks from a list of rule objects,
  #      avoiding code duplication for each port.
  dynamic "ingress" {
    for_each = local.public_alb_ingress_rules
    content {
      description = ingress.value.description
      from_port   = ingress.value.from_port
      to_port     = ingress.value.to_port
      protocol    = ingress.value.protocol
      cidr_blocks = ingress.value.cidr_blocks
    }
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-public-alb-sg"
    }
  )

  # Concept Demonstrated: lifecycle create_before_destroy
  # Why: When security group rules change, Terraform must create the new SG
  #      before destroying the old one to avoid downtime for attached resources.
  lifecycle {
    create_before_destroy = true
  }
}

# ==============================================================================
# INTERNAL ALB SECURITY GROUP
# ==============================================================================

# Resource: Security Group for Internal ALB
# Why: The internal ALB only accepts traffic from Frontend EC2 instances
#      within the VPC. Never from the internet.
resource "aws_security_group" "internal_alb" {
  name        = "${local.name_prefix}-internal-alb-sg"
  description = "Security group for the internal Application Load Balancer"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTP from VPC (Frontend EC2 -> Internal ALB)"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-internal-alb-sg"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

# ==============================================================================
# FRONTEND EC2 SECURITY GROUP
# ==============================================================================

# Resource: Security Group for Frontend EC2 instances
# Why: Frontend instances serve Nginx on port 80 and only accept traffic
#      from the Public ALB security group.
resource "aws_security_group" "frontend_ec2" {
  name        = "${local.name_prefix}-frontend-ec2-sg"
  description = "Security group for Frontend EC2 instances"
  vpc_id      = var.vpc_id

  ingress {
    description     = "HTTP from Public ALB only"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.public_alb.id]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-frontend-ec2-sg"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

# ==============================================================================
# BACKEND EC2 SECURITY GROUP
# ==============================================================================

# Resource: Security Group for Backend EC2 instances
# Why: Backend instances run microservices on ports 3001, 3002, 3003 and
#      only accept traffic from the Internal ALB security group.
# Concept Demonstrated: Dynamic blocks with local list of objects
resource "aws_security_group" "backend_ec2" {
  name        = "${local.name_prefix}-backend-ec2-sg"
  description = "Security group for Backend EC2 instances"
  vpc_id      = var.vpc_id

  # Concept Demonstrated: dynamic block iterating service ports
  # Why: Each backend service runs on a different port. Dynamic blocks
  #      generate one ingress rule per service port automatically.
  dynamic "ingress" {
    for_each = local.backend_service_ports
    content {
      description     = "${ingress.value.description} from Internal ALB"
      from_port       = ingress.value.port
      to_port         = ingress.value.port
      protocol        = "tcp"
      security_groups = [aws_security_group.internal_alb.id]
    }
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-backend-ec2-sg"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

# ==============================================================================
# RDS SECURITY GROUP
# ==============================================================================

# Resource: Security Group for RDS PostgreSQL
# Why: RDS must only accept connections on port 5432 from backend EC2 instances.
#      No internet access, no frontend access — database is fully isolated.
# Concept Demonstrated: Security group referencing another security group
resource "aws_security_group" "rds" {
  name        = "${local.name_prefix}-rds-sg"
  description = "Security group for RDS PostgreSQL"
  vpc_id      = var.vpc_id

  ingress {
    description     = "PostgreSQL from Backend EC2 only"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.backend_ec2.id]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-rds-sg"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}
