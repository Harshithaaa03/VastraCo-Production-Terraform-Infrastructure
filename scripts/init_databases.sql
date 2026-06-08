-- ==============================================================================
-- File: scripts/init_databases.sql
-- Description: Post-deployment initialization script for the shared PostgreSQL RDS instance.
-- Usage: Connect to the master database via psql and execute this script.
--
-- Example:
-- psql -h <rds_endpoint> -U <master_username> -d vastraco_shared -f scripts/init_databases.sql
-- ==============================================================================

-- 1. Create the application-specific users matching the Terraform Secrets Manager credentials
CREATE USER vastraco_user WITH PASSWORD 'users_pass_123';
CREATE USER vastraco_product WITH PASSWORD 'products_pass_123';
CREATE USER vastraco_order WITH PASSWORD 'orders_pass_123';

-- 2. Create the logical databases and assign ownership
CREATE DATABASE users_db OWNER vastraco_user;
CREATE DATABASE products_db OWNER vastraco_product;
CREATE DATABASE orders_db OWNER vastraco_order;

-- 3. Grant all privileges to the respective service users
GRANT ALL PRIVILEGES ON DATABASE users_db TO vastraco_user;
GRANT ALL PRIVILEGES ON DATABASE products_db TO vastraco_product;
GRANT ALL PRIVILEGES ON DATABASE orders_db TO vastraco_order;
