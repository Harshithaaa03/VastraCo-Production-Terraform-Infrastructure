# ==============================================================================
# File: modules/vpc/main.tf
# Description: VPC, Subnets, Internet Gateway, NAT Gateway, Route Tables.
# Concepts: Data Sources, count, for_each, depends_on, Splat Expressions,
#           Conditional Expressions, Locals, lifecycle.
# ==============================================================================

# ==============================================================================
# DATA SOURCES
# ==============================================================================

# Concept Demonstrated: Data Source (aws_availability_zones)
# Why: Dynamically fetch available AZs instead of hardcoding us-east-1a, us-east-1b.
# Production Use Case: Makes the module portable across regions without code changes.
data "aws_availability_zones" "available" {
  state = "available"
}

# ==============================================================================
# LOCAL VARIABLES
# ==============================================================================

# Concept Demonstrated: Locals
# Why: Centralize naming conventions and AZ references to ensure consistency.
locals {
  name_prefix = "${lower(var.project)}-${var.environment}"

  # Use the first two available AZs dynamically
  azs = slice(data.aws_availability_zones.available.names, 0, 2)
}

# ==============================================================================
# VPC
# ==============================================================================

# Resource: VPC
# Why: The foundational networking construct. All subnets, gateways, and route
#      tables exist within this VPC boundary.
# Concept Demonstrated: Resource with boolean variables
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = var.enable_dns_support
  enable_dns_hostnames = var.enable_dns_hostnames

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-vpc"
    }
  )
}

# ==============================================================================
# INTERNET GATEWAY
# ==============================================================================

# Resource: Internet Gateway
# Why: Provides internet access to resources in public subnets.
# Concept Demonstrated: Implicit dependency (references aws_vpc.main.id)
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-igw"
    }
  )
}

# ==============================================================================
# PUBLIC SUBNETS
# ==============================================================================

# Resource: Public Subnets
# Why: Host public-facing resources like ALBs and NAT Gateways.
# Concept Demonstrated: count with element() and index-based iteration
# Production Use Case: Multi-AZ deployment for high availability.
resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = local.azs[count.index]
  map_public_ip_on_launch = true

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-public-${local.azs[count.index]}"
      Tier = "Public"
    }
  )
}

# ==============================================================================
# PRIVATE APPLICATION SUBNETS
# ==============================================================================

# Resource: Private App Subnets
# Why: Host EC2 instances running Docker containers (frontend, backend services).
#      These subnets have no direct internet access — they route outbound traffic
#      through the NAT Gateway.
# Concept Demonstrated: count
resource "aws_subnet" "private_app" {
  count = length(var.private_app_cidrs)

  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_app_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-private-app-${local.azs[count.index]}"
      Tier = "Private-App"
    }
  )
}

# ==============================================================================
# PRIVATE DATABASE SUBNETS
# ==============================================================================

# Resource: Private DB Subnets
# Why: Host RDS PostgreSQL instances. Completely isolated from the internet.
#      No NAT Gateway route is needed — databases should not make outbound calls.
# Concept Demonstrated: count
resource "aws_subnet" "private_db" {
  count = length(var.private_db_cidrs)

  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_db_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-private-db-${local.azs[count.index]}"
      Tier = "Private-DB"
    }
  )
}

# ==============================================================================
# ELASTIC IP FOR NAT GATEWAY
# ==============================================================================

# Resource: Elastic IP
# Why: A static public IP is required for the NAT Gateway.
# Concept Demonstrated: count (conditional resource creation based on variable)
# Production Use Case: Single NAT Gateway for cost optimization in non-prod,
#                      multiple NAT Gateways for HA in production.
resource "aws_eip" "nat" {
  count  = var.nat_gateway_count
  domain = "vpc"

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-nat-eip-${count.index + 1}"
    }
  )

  # Concept Demonstrated: depends_on
  # Why: The EIP allocation requires the IGW to exist first because NAT Gateway
  #      needs internet connectivity through the IGW.
  depends_on = [
    aws_internet_gateway.main
  ]
}

# ==============================================================================
# NAT GATEWAY
# ==============================================================================

# Resource: NAT Gateway
# Why: Allows private subnet resources to reach the internet (e.g., pull Docker
#      images from Docker Hub) without being directly accessible from the internet.
# Concept Demonstrated: count, depends_on
# Production Use Case: ONE NAT Gateway for cost optimization. Each NAT Gateway
#                      costs ~$32/month + data processing charges.
resource "aws_nat_gateway" "main" {
  count = var.nat_gateway_count

  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-nat-gw-${count.index + 1}"
    }
  )

  # Concept Demonstrated: depends_on (explicit)
  # Why: NAT Gateway requires the Internet Gateway to be fully provisioned
  #      before it can route traffic. AWS API will fail without this.
  depends_on = [
    aws_internet_gateway.main
  ]
}

# ==============================================================================
# ROUTE TABLES
# ==============================================================================

# --- Public Route Table ---
# Why: Routes 0.0.0.0/0 through the Internet Gateway for public subnet resources.
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  # Concept Demonstrated: Inline route block
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-public-rt"
      Tier = "Public"
    }
  )
}

# --- Private App Route Table ---
# Why: Routes 0.0.0.0/0 through the NAT Gateway so private EC2 instances can
#      pull Docker images and access AWS APIs (Secrets Manager, SSM, etc.)
# Concept Demonstrated: count (one route table per NAT GW for HA scenarios,
#                       or shared single route table for cost-optimized setups)
resource "aws_route_table" "private_app" {
  count  = var.nat_gateway_count
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main[count.index].id
  }

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-private-app-rt-${count.index + 1}"
      Tier = "Private-App"
    }
  )
}

# --- Private DB Route Table ---
# Why: Database subnets should have NO internet route (no 0.0.0.0/0 route).
#      This is a security best practice — databases must never initiate
#      outbound internet connections.
resource "aws_route_table" "private_db" {
  vpc_id = aws_vpc.main.id

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-private-db-rt"
      Tier = "Private-DB"
    }
  )
}

# ==============================================================================
# ROUTE TABLE ASSOCIATIONS
# ==============================================================================

# --- Public Subnet Associations ---
# Concept Demonstrated: count with index-based mapping
resource "aws_route_table_association" "public" {
  count = length(var.public_subnet_cidrs)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# --- Private App Subnet Associations ---
# Why: All private app subnets share the single NAT Gateway route table.
# Concept Demonstrated: Conditional expression with modulo for HA distribution.
#   - With 1 NAT GW: Both subnets route through the same NAT GW (index 0).
#   - With 2 NAT GWs: Each subnet routes through its own AZ-specific NAT GW.
resource "aws_route_table_association" "private_app" {
  count = length(var.private_app_cidrs)

  subnet_id      = aws_subnet.private_app[count.index].id
  route_table_id = aws_route_table.private_app[count.index % var.nat_gateway_count].id
}

# --- Private DB Subnet Associations ---
# Why: DB subnets share a single route table with no internet route.
resource "aws_route_table_association" "private_db" {
  count = length(var.private_db_cidrs)

  subnet_id      = aws_subnet.private_db[count.index].id
  route_table_id = aws_route_table.private_db.id
}
