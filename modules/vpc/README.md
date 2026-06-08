# Phase 2: Networking Module (VPC)

This module provisions the complete VPC networking stack for the **VastraCo** e-commerce platform.

---

## 1. Architecture Overview

```
                          ┌──────────────────────────────────────────────────┐
                          │                 VPC: 10.0.0.0/16                │
                          │                                                  │
                          │   ┌─────────────┐         ┌─────────────┐       │
                          │   │  us-east-1a │         │  us-east-1b │       │
                          │   └──────┬──────┘         └──────┬──────┘       │
            Internet      │          │                       │              │
               │          │   ┌──────┴──────┐         ┌──────┴──────┐      │
               ▼          │   │   Public    │         │   Public    │      │
          ┌────────┐      │   │ 10.0.1.0/24│         │ 10.0.2.0/24│      │
          │  IGW   │◄─────┤   │  (ALB/NAT) │         │   (ALB)    │      │
          └────────┘      │   └──────┬──────┘         └─────────────┘      │
                          │          │                                      │
                          │     ┌────┴────┐                                │
                          │     │ NAT GW  │  (Single — Cost Optimized)     │
                          │     └────┬────┘                                │
                          │          │                                      │
                          │   ┌──────┴──────┐         ┌─────────────┐      │
                          │   │ Private App │         │ Private App │      │
                          │   │10.0.11.0/24│         │10.0.12.0/24│      │
                          │   │  (EC2/ASG) │         │  (EC2/ASG) │      │
                          │   └─────────────┘         └─────────────┘      │
                          │                                                  │
                          │   ┌─────────────┐         ┌─────────────┐      │
                          │   │ Private DB  │         │ Private DB  │      │
                          │   │10.0.21.0/24│         │10.0.22.0/24│      │
                          │   │   (RDS)    │         │   (RDS)    │      │
                          │   └─────────────┘         └─────────────┘      │
                          │                                                  │
                          └──────────────────────────────────────────────────┘
```

---

## 2. Resources Created

| Resource | Count | Purpose |
| :--- | :---: | :--- |
| VPC | 1 | Core network boundary |
| Internet Gateway | 1 | Public internet access |
| Public Subnets | 2 | ALBs, NAT Gateway |
| Private App Subnets | 2 | EC2/ASG instances |
| Private DB Subnets | 2 | RDS PostgreSQL |
| Elastic IP | 1 | Static IP for NAT GW |
| NAT Gateway | 1 | Private subnet outbound |
| Public Route Table | 1 | Routes to IGW |
| Private App Route Tables | 1 | Routes to NAT GW |
| Private DB Route Table | 1 | No internet route |
| Route Table Associations | 6 | Subnet-to-RT mappings |

**Total: 17 resources**

---

## 3. Terraform Concepts Demonstrated

| Concept | Where Used | Why |
| :--- | :--- | :--- |
| **Data Source** | `aws_availability_zones.available` | Dynamically fetch AZs instead of hardcoding |
| **Locals** | `name_prefix`, `azs` | Centralized naming and AZ slicing |
| **count** | Subnets, EIP, NAT GW, Route Tables | Create multiple instances from a single resource block |
| **Splat Expressions** | `outputs.tf` — `[*].id` | Extract list of IDs from counted resources |
| **For Expressions** | `outputs.tf` — AZ-to-Subnet maps | Transform resource lists into lookup maps |
| **depends_on** | NAT GW → IGW, EIP → IGW | Explicit ordering for resources with implicit-only deps |
| **Conditional Expression** | `nat_gateway_count` in root | `prod ? 2 : 1` NAT Gateways |
| **Variable Validation** | CIDR, subnet count checks | Early failure before API calls |
| **Workspaces** | Root `main.tf` | `terraform.workspace` used in naming and conditionals |

---

## 4. Dependencies

```
Internet Gateway ──────── depends_on ──► VPC
NAT Gateway ───────────── depends_on ──► Internet Gateway
Elastic IP ────────────── depends_on ──► Internet Gateway
Public Subnets ────────── depends_on ──► VPC
Private App Subnets ───── depends_on ──► VPC
Private DB Subnets ────── depends_on ──► VPC
Public Route Table ────── depends_on ──► Internet Gateway (via route)
Private App Route Table ── depends_on ──► NAT Gateway (via route)
Route Table Associations ─ depends_on ──► Subnets + Route Tables
```

---

## 5. Deployment Steps

```bash
cd c:/VastraCo-project-2

# Initialize with backend configuration
terraform init \
  -backend-config="bucket=<bucket-name-from-bootstrap>" \
  -backend-config="dynamodb_table=<lock-table-from-bootstrap>"

# Select workspace
terraform workspace select dev

# Format and validate
terraform fmt -recursive
terraform validate

# Plan and review
terraform plan

# Apply
terraform apply
```

---

## 6. Testing Steps

1. **Validate**: `terraform validate` — Confirm syntax correctness.
2. **Plan Review**: `terraform plan` — Confirm 17 resources to add.
3. **Post-Apply Verification**:
   ```bash
   # Confirm VPC exists
   aws ec2 describe-vpcs --filters "Name=tag:Name,Values=vastraco-dev-vpc"

   # Confirm subnets
   aws ec2 describe-subnets --filters "Name=vpc-id,Values=<vpc-id>"

   # Confirm NAT Gateway is active
   aws ec2 describe-nat-gateways --filter "Name=vpc-id,Values=<vpc-id>"
   ```

---

## 7. Interview Questions & Answers

### Q1: Why use a data source for Availability Zones instead of hardcoding?
**Answer**: Hardcoding AZ names (e.g., `us-east-1a`) makes the code region-specific. Using `data.aws_availability_zones.available` dynamically fetches AZs at plan time, making the module portable across any AWS region without code changes.

### Q2: Why use only ONE NAT Gateway instead of one per AZ?
**Answer**: Each NAT Gateway costs ~$32/month plus data processing fees. For development and staging, a single NAT Gateway is sufficient. In production, we conditionally create 2 NAT Gateways (one per AZ) using `terraform.workspace == "prod" ? 2 : 1` for high availability. If the single NAT Gateway's AZ goes down, private subnets in the other AZ lose internet access.

### Q3: Why does the Private DB Route Table have no 0.0.0.0/0 route?
**Answer**: Databases should never initiate outbound internet connections. A DB route table without an internet route is a security best practice that prevents data exfiltration. The DB only accepts inbound connections from the private app subnets via security groups.

### Q4: What is a Splat Expression and where is it used?
**Answer**: A splat expression (`[*]`) is shorthand for extracting a single attribute from all instances of a counted resource. For example, `aws_subnet.public[*].id` returns `["subnet-abc123", "subnet-def456"]`. It replaces verbose `for` expressions when you need a simple flat list. Used in outputs to expose subnet ID lists to other modules.

### Q5: Why is `depends_on` explicit on the NAT Gateway referencing the IGW?
**Answer**: While Terraform can infer dependencies from resource attribute references, the NAT Gateway doesn't directly reference the IGW in its configuration. However, the NAT Gateway requires the IGW to be operational before it can route traffic. Without `depends_on`, Terraform may attempt to create the NAT Gateway before the IGW is ready, causing a deployment failure.
