#!/bin/bash
# ==============================================================================
# File: modules/ec2/user_data/backend_a.sh.tpl
# Description: User-data script for Backend EC2 instances (Zone A).
# Concepts: Secrets Manager retrieval, JQ parsing, Docker multi-container run.
# ==============================================================================

# Exit immediately if a command exits with a non-zero status
set -e

# Update packages and install Docker
yum update -y
yum install -y docker

# Start and enable Docker service
systemctl start docker
systemctl enable docker

# Install jq for JSON parsing
yum install -y jq

# Retrieve Secrets from Secrets Manager using the Instance Profile credentials
echo "Retrieving secrets from Secrets Manager..."

USER_DB_SECRET=$(aws secretsmanager get-secret-value --secret-id "${user_db_secret_arn}" --region "${aws_region}" --query SecretString --output text)
PRODUCT_DB_SECRET=$(aws secretsmanager get-secret-value --secret-id "${product_db_secret_arn}" --region "${aws_region}" --query SecretString --output text)
JWT_SECRET_JSON=$(aws secretsmanager get-secret-value --secret-id "${jwt_secret_arn}" --region "${aws_region}" --query SecretString --output text)

# Parse Database Credentials using jq
DB_USER_USER=$(echo "$USER_DB_SECRET" | jq -r '.DB_USER')
DB_PASS_USER=$(echo "$USER_DB_SECRET" | jq -r '.DB_PASSWORD')
DB_NAME_USER=$(echo "$USER_DB_SECRET" | jq -r '.DB_NAME')

DB_USER_PRODUCT=$(echo "$PRODUCT_DB_SECRET" | jq -r '.DB_USER')
DB_PASS_PRODUCT=$(echo "$PRODUCT_DB_SECRET" | jq -r '.DB_PASSWORD')
DB_NAME_PRODUCT=$(echo "$PRODUCT_DB_SECRET" | jq -r '.DB_NAME')

JWT_KEY=$(echo "$JWT_SECRET_JSON" | jq -r '.JWT_SECRET')

# Run backend containers
echo "Starting backend microservice containers..."

# 1. User Service (Port 3001)
docker run -d \
  --name user-service \
  --restart always \
  -p 3001:3001 \
  -e PORT=3001 \
  -e USER_DB_HOST="${db_host}" \
  -e USER_DB_PORT=5432 \
  -e USER_DB_USER="$DB_USER_USER" \
  -e USER_DB_PASSWORD="$DB_PASS_USER" \
  -e USER_DB_NAME="$DB_NAME_USER" \
  -e JWT_SECRET="$JWT_KEY" \
  harshithasrinivas03/user-service

# 2. Product Service (Port 3002)
docker run -d \
  --name product-service \
  --restart always \
  -p 3002:3002 \
  -e PORT=3002 \
  -e PRODUCT_DB_HOST="${db_host}" \
  -e PRODUCT_DB_PORT=5432 \
  -e PRODUCT_DB_USER="$DB_USER_PRODUCT" \
  -e PRODUCT_DB_PASSWORD="$DB_PASS_PRODUCT" \
  -e PRODUCT_DB_NAME="$DB_NAME_PRODUCT" \
  harshithasrinivas03/product-service

echo "Backend A containers started successfully."
