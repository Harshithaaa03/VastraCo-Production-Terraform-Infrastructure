# VastraCo Project Technical Handover Document

This document serves as the complete technical handover for the VastraCo Production Terraform Infrastructure project. It contains all architectural decisions, operational runbooks, component designs, and talking points required for a new engineer to assume full ownership of the project.

---

## 1. Project Overview

*   **Business Purpose**: VastraCo is an e-commerce platform transitioning to a highly available, secure, and scalable cloud-native infrastructure on AWS. The infrastructure is defined entirely as code (IaC) using Terraform to ensure repeatability, disaster recovery, and environment parity (Dev/Prod).
*   **Architecture Overview**: The system uses a multi-tier architecture deployed across multiple Availability Zones. It features a public-facing Application Load Balancer routing to a Frontend Auto Scaling Group (Nginx/React). The frontend communicates with an Internal Application Load Balancer, which routes traffic to three distinct microservices (User, Product, Order) hosted across two Backend ASGs. All state is stored securely in a consolidated, private PostgreSQL RDS instance.
*   **AWS Services Used**: VPC, EC2, Auto Scaling Groups (ASG), Application Load Balancers (ALB), Relational Database Service (RDS PostgreSQL), Secrets Manager, Key Management Service (KMS), Route53, Certificate Manager (ACM), CloudFront, Web Application Firewall (WAF), CloudWatch, SNS, SQS, EventBridge, Lambda, Systems Manager (SSM) Session Manager.
*   **Terraform Modules Used**: VPC, Security, KMS, Secrets Manager, IAM, EC2, ALB, RDS, Route53, CloudFront, WAF, Monitoring, Automation (13 internal modules).

---

## 2. Final Folder Structure

```text
VastraCo-project-2/
├── bootstrap/                    # S3 Backend & DynamoDB Lock Table creation
│   ├── main.tf, variables.tf...
├── modules/                      # Reusable Terraform Modules
│   ├── alb/
│   ├── automation/               # Contains Lambda Python scripts
│   ├── cloudfront/
│   ├── ec2/                      # Contains user-data bash templates (.tpl)
│   ├── iam/
│   ├── kms/
│   ├── monitoring/
│   ├── rds/
│   ├── route53/
│   ├── secretsmanager/
│   ├── security/
│   ├── vpc/
│   └── waf/
├── scripts/                      # Auto-generated SQL init scripts
├── main.tf                       # Root Orchestration
├── variables.tf                  # Root Variables
├── outputs.tf                    # Root Outputs
├── providers.tf                  # AWS Provider & Aliases (us-east-1)
└── backend.tf                    # Remote State Configuration
```

---

## 3. All Terraform Modules

1.  **VPC**: Purpose: Networking backbone. Inputs: CIDR blocks, AZs. Outputs: Subnet IDs, VPC ID. Dependencies: None.
2.  **KMS**: Purpose: Encryption keys for Secrets Manager. Inputs: Admin ARNs. Outputs: Key ARNs. Dependencies: None.
3.  **Secrets Manager**: Purpose: Store dynamic DB credentials. Inputs: KMS Key ID, random passwords. Outputs: Secret ARNs. Dependencies: KMS.
4.  **Security**: Purpose: Stateful firewalls (Security Groups). Inputs: VPC ID. Outputs: SG IDs for ALBs, EC2, RDS. Dependencies: VPC.
5.  **IAM**: Purpose: Principle of Least Privilege access roles. Inputs: Secret ARNs, KMS ARNs. Outputs: Instance Profiles. Dependencies: KMS, Secrets Manager.
6.  **EC2**: Purpose: Compute layers (Launch Templates, ASGs). Inputs: Subnets, SG IDs, DB Endpoints, Secret ARNs. Outputs: ASG Names. Dependencies: VPC, Security, IAM, Secrets Manager, RDS, ALB.
7.  **ALB**: Purpose: Traffic routing & load balancing. Inputs: Subnets, SG IDs, VPC ID. Outputs: Target Group ARNs, ALB DNS. Dependencies: VPC, Security.
8.  **RDS**: Purpose: Persistent data storage. Inputs: DB Subnets, SG IDs. Outputs: Endpoint Address. Dependencies: VPC, Security.
9.  **Route53**: Purpose: DNS Management. Inputs: ALB DNS, CloudFront DNS. Outputs: Zone ID, ACM Certificate ARN. Dependencies: ALB, CloudFront.
10. **CloudFront**: Purpose: Global CDN caching for static assets. Inputs: ACM Cert ARN, Domain names. Outputs: Distribution DNS. Dependencies: Route53 (ACM Validation).
11. **WAF**: Purpose: L7 Security (SQLi, Rate Limiting). Inputs: CloudFront ARN. Outputs: WebACL ID. Dependencies: CloudFront.
12. **Monitoring**: Purpose: Observability. Inputs: ASG Names, ALB ARNs. Outputs: SNS Topic ARN. Dependencies: EC2, ALB.
13. **Automation**: Purpose: Event-driven infrastructure tagging. Inputs: None (Listens to AWS API). Outputs: Lambda ARN. Dependencies: None.

---

## 4. Networking Design

*   **VPC**: Custom VPC configured across 2 Availability Zones.
*   **Subnets**: 
    *   *Public*: Hosts ALBs and NAT Gateways.
    *   *Private App*: Hosts Frontend and Backend EC2 ASGs. No inbound internet access.
    *   *Private DB*: Hosts the RDS instance. Fully isolated.
*   **Route Tables**: Public subnets route `0.0.0.0/0` to Internet Gateway. Private subnets route `0.0.0.0/0` to a single NAT Gateway (cost optimization).
*   **Security Groups**: Chained sequentially. Public ALB -> Frontend EC2 -> Internal ALB -> Backend EC2 -> RDS.

---

## 5. Compute Design

*   **Frontend ASG** (`t2.micro`): Runs Nginx and the React frontend. Fetches configuration via `user-data`.
*   **Backend A ASG** (`t2.micro`): Runs the User Service (Port 3001) and Product Service (Port 3002) Docker containers.
*   **Backend B ASG** (`t2.micro`): Dedicated to the Order Service (Port 3003) due to anticipated high transaction volume.
*   **User-Data Flow**: Instances boot -> assume IAM role -> fetch dynamic passwords from Secrets Manager -> inject as environment variables -> pull Docker images -> start containers.

---

## 6. Load Balancer Design

*   **Public ALB**: Internet-facing. Listens on HTTP (80) and HTTPS (443). Forwards traffic to the Frontend ASG Target Group.
*   **Internal ALB**: Private facing. Receives traffic strictly from Frontend instances. Uses Listener Rules to perform path-based routing:
    *   `/api/users*` -> User Service TG
    *   `/api/products*` -> Product Service TG
    *   `/api/orders*` -> Order Service TG

---

## 7. Database Design

*   **Configuration**: A single shared PostgreSQL 15.7 RDS instance (`db.t3.micro`) deployed in private database subnets to reduce costs while supporting multiple microservices.
*   **Secrets Manager (Option B)**: Terraform generates highly secure, random passwords dynamically during deployment. These are stored in Secrets Manager.
*   **Initialization**: Terraform dynamically creates `scripts/init_databases.sql` populated with the random passwords. Post-deployment, administrators run this script manually via SSM to create `users_db`, `products_db`, and `orders_db` and map permissions.

---

## 8. Route53, ACM, CloudFront, and WAF Design

*   **Route53**: Manages the `vastraco.online` hosted zone. Uses A-Alias records pointing directly to CloudFront.
*   **ACM**: Provisions an SSL/TLS certificate in `us-east-1` (required for CloudFront) and uses DNS validation via Route53.
*   **CloudFront**: Caches static assets for `cdn.vastraco.online` and accelerates global delivery for the main application.
*   **WAF**: Attached to the CloudFront distribution to block SQL Injection attempts and rate-limit abusive IP addresses.

---

## 9. IAM Roles and Permissions

*   **EC2 Instance Profiles**: Granted strict least-privilege policies to read *only* their specific ARNs from Secrets Manager and KMS. Contains the `AmazonSSMManagedInstanceCore` policy for secure remote access without SSH keys.
*   **Lambda Execution Roles**: Granted permissions to describe EC2 instances and create tags for the automation workflows.

---

## 10. KMS Keys

Customer Managed Keys (CMKs) are provisioned specifically for encrypting Secrets Manager secrets, ensuring data is encrypted at rest using keys completely controlled by the infrastructure team, rather than default AWS keys.

---

## 11. CloudWatch Monitoring

*   **Dashboards**: A centralized dashboard tracks ASG CPU Utilization and ALB Request Counts.
*   **Alarms**: CloudWatch Alarms are configured to trigger if CPU exceeds 80% or if ALB HTTP 5XX error rates spike.
*   **SNS & SQS**: Alarms publish to an SNS Topic, which triggers email alerts and pushes events into an SQS queue for reliable external processing (dead-letter queue style).

---

## 12. SNS, SQS, Lambda, EventBridge Automation

*   **EventBridge**: Monitors AWS CloudTrail for `RunInstances` API calls.
*   **Lambda**: When an EC2 instance is launched, EventBridge triggers a Python Lambda function that automatically applies metadata tags (e.g., `AutoTagged: True`) to the new instance, enforcing organizational tagging compliance.

---

## 13. SSM Session Manager Configuration

**Architecture Requirement: NO BASTION HOSTS.**
All administrative access to private EC2 instances (such as for database initialization or debugging) is done securely via AWS Systems Manager (SSM) Session Manager. This eliminates the need for public IP addresses, SSH keys, or opening port 22 in Security Groups.

---

## 14. Terraform Backend Design

*   **S3 State**: Terraform state (`.tfstate`) is stored remotely in an encrypted S3 bucket provisioned by the `/bootstrap` module.
*   **DynamoDB Locking**: State locks are managed via a DynamoDB table, preventing race conditions if multiple engineers run `terraform apply` simultaneously.
*   **Workspaces**: State is separated into logical environments (e.g., `dev`, `prod`) using `terraform workspace`, ensuring test infrastructure does not overwrite production state.

---

## 15. Terraform Concepts Implemented

*   **Variables/Validation**: Custom regex validation on `var.environment` to ensure only `dev`, `staging`, or `prod` are permitted.
*   **Sensitive Variables**: Using `sensitive = true` or storing values directly in Secrets Manager.
*   **Locals**: Consolidating naming conventions (`${var.project}-${var.environment}`) and dynamic block maps.
*   **Data Sources**: Utilizing `data "aws_ami"` to dynamically fetch the latest Amazon Linux 2023 image.
*   **count & for_each**: Used `for_each` heavily in the Secrets Manager module to iterate over maps of credentials.
*   **depends_on**: Explicitly wired IAM policies to KMS, and CloudFront to ACM Validation.
*   **lifecycle**: Added `create_before_destroy = true` to Security Groups to prevent downtime during updates.
*   **dynamic blocks**: Used in Security Groups to generate ingress rules dynamically from a list of ports.
*   **templatefile()**: Injects Terraform variables directly into the EC2 bash `user_data` scripts.
*   **provider aliases**: Defined a specific `aws.us_east_1` provider alias for ACM certificates required by CloudFront.
*   **local_file**: Dynamically generates the `scripts/init_databases.sql` script on the local machine using secure Terraform states.

---

## 16. Manual Steps Before Deployment

1.  **Domain Acquisition**: Ensure you have purchased `vastraco.online`.
2.  **Nameserver Delegation**: If registered outside of AWS, update your registrar with the Route53 NS records output by Terraform.

---

## 17. Manual Steps After Deployment

1.  **Database Initialization**: 
    *   Connect to a Backend EC2 instance using SSM Session Manager.
    *   Run `psql -h <rds_endpoint> -U vastraco_master -d vastraco_shared -f scripts/init_databases.sql`
2.  **Verify Images**: Ensure your Docker Hub images (`harshithasrinivas03/user-service`, etc.) are public.
3.  **Upload S3 Assets**: Push product images to your `cdn.vastraco.online` S3 bucket.
4.  **Confirm SNS**: Click the confirmation link in your email inbox to activate CloudWatch alerts.

---

## 18. Deployment Runbook

**Step 1: Bootstrap the Backend**
```bash
cd bootstrap
terraform init
terraform apply -auto-approve
```
**Step 2: Initialize Root Project**
```bash
cd ..
terraform init
```
**Step 3: Create Workspace**
```bash
terraform workspace new prod
# Or select if it exists: terraform workspace select prod
```
**Step 4: Plan and Apply**
```bash
terraform plan
terraform apply
```

---

## 19. Rollback Procedure

If a deployment fails or corrupts the environment:
1.  **Terraform State Rollback**: Terraform tracks prior states. You can use `git checkout` to return to the last known good code commit, run `terraform plan` to view the infrastructure drift, and `terraform apply` to revert the physical infrastructure to the safe state.
2.  **Database Rollback**: Utilize RDS Automated Snapshots to restore the database to a point-in-time prior to the failed deployment.

---

## 20. Destroy Procedure

To cleanly teardown the entire infrastructure and stop billing:
1.  **Root Teardown**: `terraform destroy -auto-approve`
    *(Note: You must manually empty any S3 buckets containing files, or Terraform will fail to delete them.)*
2.  **Bootstrap Teardown**: `cd bootstrap && terraform destroy -auto-approve`

---

## 21. Known Risks and Assumptions

*   **Single NAT Gateway**: For cost optimization, only one NAT Gateway is deployed. If the AZ hosting the NAT Gateway goes down, instances in the other AZ will temporarily lose outbound internet access.
*   **RDS Instance Size**: `db.t3.micro` is currently used. If production transaction volumes surge, this will become a bottleneck and should be scaled up to `m5` series instances.
*   **Docker Hub Rate Limits**: Pulling unauthenticated images from Docker Hub on Auto Scaling instances may eventually trigger IP rate limiting. Consider migrating to Amazon ECR.

---

## 22. Estimated Monthly Cost

The expected baseline infrastructure cost is roughly **$50 - $80 / month**:
*   **Compute**: 3x `t2.micro` instances (~$25/mo)
*   **Database**: 1x `db.t3.micro` PostgreSQL (~$13/mo)
*   **Networking**: 1x NAT Gateway (~$32/mo)
*   **Load Balancing**: 2x ALBs (~$32/mo)
*(Note: If utilizing a new AWS Account under the Free Tier, Compute and DB costs will be significantly mitigated).*

---

## 23. Presentation Talking Points

When presenting this project to leadership or during an interview:
*   **"Security First Approach"**: Highlight the isolation of databases in private subnets, the elimination of Bastion hosts in favor of SSM, and the dynamic generation of secrets.
*   **"Highly Modular Design"**: Emphasize how the project was split into 13 modules, making it easily testable, reusable, and team-friendly.
*   **"Modern DevSecOps"**: Discuss the integration of EventBridge and Lambda for automated compliance tagging, ensuring infrastructure remains standardized without manual oversight.

---

## 24. Interview Questions and Answers

**Q: Why did you use two separate Backend ASGs instead of one?**
*A: The Order Service required different scaling profiles and dependencies compared to the User/Product services. Isolating it into its own ASG ensures that a surge in browsing (Product Service) doesn't consume the compute resources needed for checkout (Order Service).*

**Q: Why use Secrets Manager over just passing variables in Terraform?**
*A: Passing variables directly leaves sensitive data in plaintext within the state file or logs. Secrets Manager encrypts data at rest via KMS, allows for automatic rotation policies, and enables EC2 instances to fetch credentials dynamically at boot via IAM roles.*

**Q: How did you solve the chicken-and-egg problem with CloudFront and ACM?**
*A: CloudFront requires ACM certificates to exist specifically in the `us-east-1` region. I utilized Terraform Provider Aliases to explicitly deploy the ACM module to `us-east-1` while the rest of the infrastructure resides in the default region, passing the ARN cross-region via outputs.*

---

## 25. Final Deployment Checklist

- [x] Code is formatted (`terraform fmt`)
- [x] Modules successfully validate (`terraform validate`)
- [x] Git repository initialized and pushed
- [x] Handover document generated and reviewed
- [ ] Bootstrap `terraform apply` completed
- [ ] Production `terraform apply` completed
- [ ] SSM Session Manager database initialization executed
- [ ] Live endpoint (`https://vastraco.online`) verified

***

**End of Document.** You are now ready to take the helm. Happy deploying!
