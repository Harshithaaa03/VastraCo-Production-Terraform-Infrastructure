# ==============================================================================
# File: modules/vpc/outputs.tf
# Description: Outputs from the VPC module consumed by other modules.
# Concepts: Outputs, Splat Expressions, For Expressions.
# ==============================================================================

# ---------------------------------------------------------------------------
# VPC Outputs
# ---------------------------------------------------------------------------

output "vpc_id" {
  value       = aws_vpc.main.id
  description = "The ID of the VPC."
}

output "vpc_cidr_block" {
  value       = aws_vpc.main.cidr_block
  description = "The CIDR block of the VPC."
}

# ---------------------------------------------------------------------------
# Subnet Outputs
# ---------------------------------------------------------------------------

# Concept Demonstrated: Splat Expression [*]
# Why: Extracts a list of IDs from a list of resources created with count.
# Production Use Case: Passing subnet ID lists to ASGs, ALBs, and RDS subnet groups.
output "public_subnet_ids" {
  value       = aws_subnet.public[*].id
  description = "List of public subnet IDs."
}

output "private_app_subnet_ids" {
  value       = aws_subnet.private_app[*].id
  description = "List of private application subnet IDs."
}

output "private_db_subnet_ids" {
  value       = aws_subnet.private_db[*].id
  description = "List of private database subnet IDs."
}

# Concept Demonstrated: For Expressions
# Why: Creates a map of AZ name to subnet ID for flexible lookups.
output "public_subnet_az_map" {
  value       = { for s in aws_subnet.public : s.availability_zone => s.id }
  description = "Map of Availability Zone to public subnet ID."
}

output "private_app_subnet_az_map" {
  value       = { for s in aws_subnet.private_app : s.availability_zone => s.id }
  description = "Map of Availability Zone to private app subnet ID."
}

output "private_db_subnet_az_map" {
  value       = { for s in aws_subnet.private_db : s.availability_zone => s.id }
  description = "Map of Availability Zone to private DB subnet ID."
}

# ---------------------------------------------------------------------------
# Availability Zone Outputs
# ---------------------------------------------------------------------------

output "availability_zones" {
  value       = local.azs
  description = "List of Availability Zones used by this VPC."
}

# ---------------------------------------------------------------------------
# Gateway Outputs
# ---------------------------------------------------------------------------

output "internet_gateway_id" {
  value       = aws_internet_gateway.main.id
  description = "The ID of the Internet Gateway."
}

output "nat_gateway_ids" {
  value       = aws_nat_gateway.main[*].id
  description = "List of NAT Gateway IDs."
}

output "nat_eip_public_ips" {
  value       = aws_eip.nat[*].public_ip
  description = "List of Elastic IP public addresses assigned to NAT Gateways."
}

# ---------------------------------------------------------------------------
# Route Table Outputs
# ---------------------------------------------------------------------------

output "public_route_table_id" {
  value       = aws_route_table.public.id
  description = "The ID of the public route table."
}

output "private_app_route_table_ids" {
  value       = aws_route_table.private_app[*].id
  description = "List of private app route table IDs."
}

output "private_db_route_table_id" {
  value       = aws_route_table.private_db.id
  description = "The ID of the private DB route table."
}
