# VastraCo Production-Grade AWS Infrastructure

This repository contains the Terraform configuration for VastraCo's modular, high-availability AWS cloud infrastructure.

## Architecture

The VastraCo architecture consists of the following components:
- **VPC & Networking**: Multi-AZ public and private subnets, with a single NAT Gateway for cost optimization.
- **Frontend Layer**: `t2.micro` instances in an Auto Scaling Group running Nginx and the Frontend microservice Docker container.
- **Backend A Layer**: `t2.micro` instances running the User and Product microservices.
- **Backend B Layer**: `t2.micro` instances running the Order microservice for independent scaling.
- **Database Layer**: A consolidated PostgreSQL RDS instance hosting three logical databases (`users_db`, `products_db`, `orders_db`).
- **Edge Layer**: CloudFront distribution serving static assets from S3 and routing dynamic API traffic (`/api/*`) to the Public ALB. Protected by AWS WAF.
- **Automation & Operations**: CloudWatch Alarms trigger SNS notifications, and EventBridge triggers an Auto-Tagging Lambda function upon EC2 instance launch.

## ⚠️ Important DNS & Hosted Zone Documentation

If `vastraco.online` is registered outside Route53, you must manually update your domain registrar nameservers with the Route53 hosted zone NS records *after* running `terraform apply`. Terraform will pause at the ACM certificate validation step until DNS propagates.

The DNS architecture relies strictly on:
- `vastraco.online`
- `cdn.vastraco.online`

Both route directly to the CloudFront distribution via Route53 A Alias records. API traffic routes through the frontend path rules (`/api/*`) and does not use a dedicated API subdomain.

## Deployment Guide

### Prerequisites
- AWS CLI configured with appropriate permissions.
- Terraform v1.5+ installed.
- Predefined application credentials stored securely in AWS Secrets Manager by Terraform.
- A registered domain (`vastraco.online`).

### 1. Bootstrap State Infrastructure
Navigate to the `bootstrap/` directory to create the S3 state bucket and DynamoDB locking table.
```bash
cd bootstrap
terraform init
terraform apply
cd ..
```

### 2. Provision Main Infrastructure
Initialize the root module and select your environment workspace.
```bash
terraform init
terraform workspace new prod
terraform apply
```

### 3. Manual Steps Required
1. **Purchase / ownership of `vastraco.online`**: Ensure you own the domain.
2. **Route53 nameserver update (if domain registrar is external)**: Update your domain registrar with the 4 NS records outputted by Terraform.
3. **Database Initialization**: Execute the auto-generated SQL initialization script located at `scripts/init_databases.sql`.
   - Connect via AWS Systems Manager (SSM) Session Manager to one of the internal Backend EC2 instances. Do not use a bastion host.
   - Example: `psql -h <rds_endpoint> -U <master_user> -d vastraco_shared -f scripts/init_databases.sql`
   - This creates `users_db`, `products_db`, and `orders_db` and maps them to the application users using securely generated random passwords.
4. **Docker Hub image availability verification**: Ensure all `harshithasrinivas03/*` microservice images are public or accessible.
5. **Upload product images to S3**: Upload the static content into the `static-assets` S3 bucket.
6. **Update product image URLs in PostgreSQL to CloudFront URLs**: Execute a SQL query mapping product database image references to `https://cdn.vastraco.online/...`.
7. **SNS email subscription confirmation**: Click the confirmation link sent to the alerts email address to enable CloudWatch alarm notifications.
8. **Final application validation testing**: Run end-to-end user tests across the infrastructure.
