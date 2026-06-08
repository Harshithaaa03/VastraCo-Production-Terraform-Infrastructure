# Phase 4: Compute Module (EC2 & Auto Scaling)

This module provisions the public Frontend layer and the private Backend layer for the **VastraCo** e-commerce platform.

---

## 1. Architecture Overview

```
                      Public Subnets (AZ1 & AZ2)
                     ┌───────────────────────────┐
                     │                           │
                     │   ┌───────────────────┐   │
                     │   │   Frontend ASG    │   │
                     │   │  (Runs Nginx &    │   │
                     │   │    Frontend       │   │
                     │   │    Container)     │   │
                     │   └─────────┬─────────┘   │
                     └─────────────┼─────────────┘
                                   │
                                   ▼ (Internal ALB - Phase 5)
                                   │
                     ┌─────────────┼─────────────┐
                     │             │             │
                     │   ┌─────────▼─────────┐   │
                     │   │    Backend ASG    │   │
                     │   │ (Runs User, Prod, │   │
                     │   │   Order Services) │   │
                     │   └───────────────────┘   │
                     │                           │
                      Private Subnets (AZ1 & AZ2)
```

---

## 2. Directory Layout

```
modules/ec2/
├── README.md
├── main.tf
├── variables.tf
├── outputs.tf
└── user_data/
    ├── frontend.sh.tpl     # Installs Docker, Nginx, pulls frontend container
    ├── nginx.conf.tpl      # Standard Nginx config routing API to Internal ALB
    ├── backend_a.sh.tpl    # Zone A script, JQ parsing, launches User/Product/Order
    └── backend_b.sh.tpl    # Zone B script (identical structure)
```

---

## 3. Terraform Concepts Demonstrated

### Nested Templating (`templatefile()`)
The frontend's Nginx configuration template (`nginx.conf.tpl`) is first parsed with `templatefile()` to dynamically insert the Internal ALB DNS name. This parsed string is then passed as a variable into the master `frontend.sh.tpl` template, allowing a single step generation of the instance's bootstrap config.

### Dynamic Blocks
Instead of repeating tagging blocks for each environment tag, a `dynamic "tag"` block iterates over the `common_tags` map and propagates tags automatically to launched EC2 instances.

### Secure Secrets Retreival (IMDSv2 & Secrets Manager)
EC2 instances utilize an IAM instance profile rather than hardcoded credentials to retrieve active DB passwords and JWT keys directly from Secrets Manager at launch. We also enforce **IMDSv2** by requiring session tokens for instance metadata retrieval.

---

## 4. Module Configuration Reference

### Inputs
| Name | Type | Description |
| :--- | :--- | :--- |
| `project` | `string` | Resource naming prefix |
| `environment` | `string` | Target workspace environment |
| `public_subnet_ids` | `list(string)` | Subnets for Frontend ASG |
| `private_app_subnet_ids` | `list(string)` | Subnets for Backend ASG |
| `frontend_sg_id` | `string` | Frontend instance SG |
| `backend_sg_id` | `string` | Backend instance SG |
| `instance_profile_name` | `string` | IAM Instance Profile name |
| `user_db_secret_arn` | `string` | Secrets Manager ARN for User DB |
| `product_db_secret_arn` | `string` | Secrets Manager ARN for Product DB |
| `order_db_secret_arn` | `string` | Secrets Manager ARN for Order DB |
| `jwt_secret_arn` | `string` | Secrets Manager ARN for JWT key |
| `db_host` | `string` | Host URL for Database endpoint |
| `internal_alb_dns` | `string` | Internal ALB DNS name |

### Outputs
| Name | Description |
| :--- | :--- |
| `frontend_launch_template_id` | ID of the frontend Launch Template |
| `backend_launch_template_id` | ID of the backend Launch Template |
| `frontend_asg_name` | Name of the frontend ASG |
| `backend_asg_name` | Name of the backend ASG |

---

## 5. Deployment and Verification Steps

### Verification Commands
1. Format files recursively:
   ```bash
   terraform fmt -recursive
   ```
2. Validate the configuration:
   ```bash
   terraform validate
   ```
3. Plan deployment:
   ```bash
   terraform plan
   ```

### Verification Logs (Manual inspection on deployed instances)
- Connect using SSM Session Manager:
  ```bash
  aws ssm start-session --target <instance-id>
  ```
- View system initialization log:
  ```bash
  tail -f /var/log/messages
  # or
  journalctl -u amazon-ssm-agent -f
  ```
- Check Docker processes running:
  ```bash
  docker ps
  ```

---

## 6. Interview Questions & Answers

### Q: Why do we use `templatefile()` instead of `template_file` data source?
**A:** The `template_file` data source is deprecated. `templatefile()` is a built-in Terraform function that is evaluated during graph calculation, yielding better readability, native type checks, and simpler composition without declaring extra resource blocks.

### Q: How does Nginx resolve the Internal ALB DNS if the ALB scales and IPs change?
**A:** Nginx resolves the DNS name of the ALB once on start/reload. For production-grade high availability, we use the upstream block which delegates resolution, or define a local resolver (e.g. standard Route53 VPC resolver `10.0.0.2` with short TTL) so Nginx periodically query-revalidates the domain name.
