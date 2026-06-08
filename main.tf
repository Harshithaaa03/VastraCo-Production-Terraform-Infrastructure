# ==============================================================================
# File: main.tf (Root)
# Description: Root module orchestrator — invokes child modules.
# Concept: Module composition, workspace-derived values, depends_on between modules.
# ==============================================================================

# ==============================================================================
# LOCAL VARIABLES
# ==============================================================================

# Concept Demonstrated: Locals with terraform.workspace
# Why: Centralize naming and tagging for reuse across all module calls.
locals {
  name_prefix = "${lower(var.project)}-${terraform.workspace}"

  common_tags = {
    Project     = var.project
    Environment = terraform.workspace
    Owner       = "Harshitha"
    ManagedBy   = "Terraform"
  }
}

# ==============================================================================
# PHASE 2: NETWORKING MODULE
# ==============================================================================

# Concept Demonstrated: Module block
# Why: Encapsulates the entire VPC networking stack into a reusable module.
module "vpc" {
  source = "./modules/vpc"

  project     = var.project
  environment = terraform.workspace

  vpc_cidr             = "10.0.0.0/16"
  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_app_cidrs    = ["10.0.11.0/24", "10.0.12.0/24"]
  private_db_cidrs     = ["10.0.21.0/24", "10.0.22.0/24"]
  enable_dns_support   = true
  enable_dns_hostnames = true

  # Concept Demonstrated: Conditional Expression with terraform.workspace
  # Why: Cost optimization — 1 NAT GW for dev, 2 for prod HA.
  nat_gateway_count = terraform.workspace == "prod" ? 2 : 1

  common_tags = local.common_tags
}

# ==============================================================================
# PHASE 3: KMS MODULE
# ==============================================================================

# Concept Demonstrated: Module with map of objects variable
# Why: Creates 3 customer-managed KMS keys from a single module call.
module "kms" {
  source = "./modules/kms"

  project     = var.project
  environment = terraform.workspace

  kms_keys = {
    secrets = {
      description             = "KMS key for Secrets Manager encryption"
      deletion_window_in_days = 7
      enable_key_rotation     = true
    }
    s3 = {
      description             = "KMS key for S3 Product Images encryption"
      deletion_window_in_days = 7
      enable_key_rotation     = true
    }
    cloudtrail = {
      description             = "KMS key for CloudTrail log encryption"
      deletion_window_in_days = 7
      enable_key_rotation     = true
    }
  }

  common_tags = local.common_tags
}

# ==============================================================================
# PHASE 3: SECRETS MANAGER MODULE
# ==============================================================================

# Concept Demonstrated: Module depends_on
# Why: Secrets Manager secrets must be encrypted with KMS keys. The KMS module
#      must complete before secrets can be created.
resource "random_password" "db_user" {
  length           = 16
  special          = true
  override_special = "_!%^"
}

resource "random_password" "db_product" {
  length           = 16
  special          = true
  override_special = "_!%^"
}

resource "random_password" "db_order" {
  length           = 16
  special          = true
  override_special = "_!%^"
}

module "secretsmanager" {
  source = "./modules/secretsmanager"

  project     = var.project
  environment = terraform.workspace

  kms_key_arn = module.kms.key_arns["secrets"]

  # Concept Demonstrated: Sensitive variable passing
  # Why: Credential values are passed to the module but never exposed in plan output.
  secrets = {
    jwt = {
      description = "JWT signing secret for authentication"
      secret_value = {
        JWT_SECRET = "vastraco_super_secret_jwt_key_change_in_prod"
      }
    }
    user-db = {
      description = "User service database credentials"
      secret_value = {
        DB_USER     = "vastraco_user"
        DB_PASSWORD = random_password.db_user.result
        DB_NAME     = "users_db"
      }
    }
    product-db = {
      description = "Product service database credentials"
      secret_value = {
        DB_USER     = "vastraco_product"
        DB_PASSWORD = random_password.db_product.result
        DB_NAME     = "products_db"
      }
    }
    order-db = {
      description = "Order service database credentials"
      secret_value = {
        DB_USER     = "vastraco_order"
        DB_PASSWORD = random_password.db_order.result
        DB_NAME     = "orders_db"
      }
    }
  }

  common_tags = local.common_tags

  depends_on = [module.kms]
}

# Concept Demonstrated: Dynamic File Generation with Sensitive Data
# Why: Guarantees the SQL initialization script always uses the exact randomly generated
#      passwords that are stored in Secrets Manager.
resource "local_file" "init_databases_sql" {
  content  = <<-EOT
-- ==============================================================================
-- File: scripts/init_databases.sql (AUTO-GENERATED BY TERRAFORM)
-- Description: Post-deployment initialization script for the shared PostgreSQL RDS instance.
-- Usage: Connect via SSM Session Manager to an internal EC2 instance and run psql.
-- ==============================================================================

CREATE USER vastraco_user WITH PASSWORD '${random_password.db_user.result}';
CREATE USER vastraco_product WITH PASSWORD '${random_password.db_product.result}';
CREATE USER vastraco_order WITH PASSWORD '${random_password.db_order.result}';

CREATE DATABASE users_db OWNER vastraco_user;
CREATE DATABASE products_db OWNER vastraco_product;
CREATE DATABASE orders_db OWNER vastraco_order;

GRANT ALL PRIVILEGES ON DATABASE users_db TO vastraco_user;
GRANT ALL PRIVILEGES ON DATABASE products_db TO vastraco_product;
GRANT ALL PRIVILEGES ON DATABASE orders_db TO vastraco_order;
EOT
  filename = "$${path.module}/scripts/init_databases.sql"
}


# ==============================================================================
# PHASE 3: SECURITY GROUPS MODULE
# ==============================================================================

# Concept Demonstrated: Module referencing outputs from another module
# Why: Security groups are created inside the VPC. The VPC module must
#      complete first to provide the vpc_id and cidr_block.
module "security" {
  source = "./modules/security"

  project     = var.project
  environment = terraform.workspace

  vpc_id   = module.vpc.vpc_id
  vpc_cidr = module.vpc.vpc_cidr_block

  common_tags = local.common_tags
}

# ==============================================================================
# PHASE 3: IAM MODULE
# ==============================================================================

# Concept Demonstrated: Module depends_on with cross-module references
# Why: IAM policies reference Secrets Manager ARNs and KMS Key ARNs.
#      Both modules must complete before IAM policies can be constructed.
module "iam" {
  source = "./modules/iam"

  project     = var.project
  environment = terraform.workspace

  secrets_arns = module.secretsmanager.secret_arn_list
  kms_key_arns = [for arn in values(module.kms.key_arns) : arn]

  common_tags = local.common_tags

  depends_on = [module.kms, module.secretsmanager]
}

# ==============================================================================
# PHASE 4: COMPUTE MODULE (EC2 & ASG)
# ==============================================================================

# Concept Demonstrated: Module composition and dependency wiring
# Why: Compute layer requires networking (subnets), security groups,
#      IAM profiles, and Secrets Manager secret ARNs to start containers.
module "ec2" {
  source = "./modules/ec2"

  project     = var.project
  environment = terraform.workspace

  public_subnet_ids      = module.vpc.public_subnet_ids
  private_app_subnet_ids = module.vpc.private_app_subnet_ids

  frontend_sg_id = module.security.frontend_ec2_sg_id
  backend_sg_id  = module.security.backend_ec2_sg_id

  instance_profile_name = module.iam.ec2_instance_profile_name

  user_db_secret_arn    = module.secretsmanager.secret_arns["user-db"]
  product_db_secret_arn = module.secretsmanager.secret_arns["product-db"]
  order_db_secret_arn   = module.secretsmanager.secret_arns["order-db"]
  jwt_secret_arn        = module.secretsmanager.secret_arns["jwt"]

  # Wired DB host from Phase 6 RDS module
  db_host          = module.rds.db_address
  internal_alb_dns = module.alb.internal_alb_dns_name

  # Auto Scaling Attachments using ARNs from ALB Phase
  frontend_tg_arn = module.alb.frontend_tg_arn
  user_tg_arn     = module.alb.user_tg_arn
  product_tg_arn  = module.alb.product_tg_arn
  order_tg_arn    = module.alb.order_tg_arn

  common_tags = local.common_tags

  depends_on = [
    module.vpc,
    module.security,
    module.iam,
    module.secretsmanager
  ]
}

# ==============================================================================
# PHASE 5: LOAD BALANCER MODULE (ALB)
# ==============================================================================

# Concept Demonstrated: Module with cross-module output references
# Why: The ALB module needs VPC ID, subnets, security group IDs, and
#      ASG names from Phases 2, 3, and 4 to wire up target groups.
module "alb" {
  source = "./modules/alb"

  project     = var.project
  environment = terraform.workspace

  vpc_id                 = module.vpc.vpc_id
  public_subnet_ids      = module.vpc.public_subnet_ids
  private_app_subnet_ids = module.vpc.private_app_subnet_ids

  public_alb_sg_id   = module.security.public_alb_sg_id
  internal_alb_sg_id = module.security.internal_alb_sg_id

  common_tags = local.common_tags

  depends_on = [
    module.vpc,
    module.security
  ]
}

# ==============================================================================
# PHASE 6: DATABASE MODULE (RDS)
# ==============================================================================

# Concept Demonstrated: Modular database provisioning
# Why: A single RDS Postgres instance hosts three logical databases
#      (users, products, orders) to consolidate resources.
module "rds" {
  source = "./modules/rds"

  project     = var.project
  environment = terraform.workspace

  private_db_subnet_ids = module.vpc.private_db_subnet_ids
  db_sg_id              = module.security.rds_sg_id

  common_tags = local.common_tags

  depends_on = [
    module.vpc,
    module.security
  ]
}

# ==============================================================================
# PHASE 7: DNS AND CERTIFICATES (ROUTE53 & ACM)
# ==============================================================================

module "route53" {
  source = "./modules/route53"

  project     = var.project
  environment = terraform.workspace

  domain_name = "vastraco.online"
  common_tags = local.common_tags

  # Concept Demonstrated: Explicit Provider Passing
  # Why: Passes the root's us-east-1 provider to the module for CloudFront ACM certs.
  providers = {
    aws.us_east_1 = aws.us_east_1
  }

  depends_on = [module.alb]
}

# ==============================================================================
# PHASE 8: CDN AND SECURITY (CLOUDFRONT & WAF)
# ==============================================================================

module "waf" {
  source = "./modules/waf"

  project     = var.project
  environment = terraform.workspace

  common_tags = local.common_tags

  providers = {
    aws.us_east_1 = aws.us_east_1
  }
}

module "cloudfront" {
  source = "./modules/cloudfront"

  project     = var.project
  environment = terraform.workspace

  domain_name         = "vastraco.online"
  zone_id             = module.route53.zone_id
  acm_certificate_arn = module.route53.certificate_arn
  public_alb_dns_name = module.alb.public_alb_dns_name
  waf_web_acl_arn     = module.waf.web_acl_arn

  common_tags = local.common_tags

  # Concept Demonstrated: Explicit Dependencies & Validation Checks
  # Why: CloudFront deployment will fail if the ACM certificate isn't fully validated.
  # By depending on module.route53, we ensure aws_acm_certificate_validation.cert completes first.
  depends_on = [module.route53, module.waf, module.alb]
}

# ==============================================================================
# PHASE 10: INFRASTRUCTURE AUTOMATION
# ==============================================================================

module "automation" {
  source = "./modules/automation"

  project     = var.project
  environment = terraform.workspace

  common_tags = local.common_tags
}

# ==============================================================================
# PHASE 9: MONITORING
# ==============================================================================

module "monitoring" {
  source = "./modules/monitoring"

  project     = var.project
  environment = terraform.workspace

  frontend_asg_name       = module.ec2.frontend_asg_name
  backend_a_asg_name      = module.ec2.backend_a_asg_name
  backend_b_asg_name      = module.ec2.backend_b_asg_name
  public_alb_arn_suffix   = module.alb.public_alb_arn_suffix
  internal_alb_arn_suffix = module.alb.internal_alb_arn_suffix
  rds_db_identifier       = module.rds.db_instance_id
  sns_topic_arn           = module.automation.sns_topic_arn

  common_tags = local.common_tags

  depends_on = [
    module.ec2,
    module.alb,
    module.rds,
    module.automation
  ]
}
