#!/bin/bash
# ==============================================================================
# File: modules/ec2/user_data/backend_b.sh.tpl
# Description: User-data script for Backend EC2 instances (Zone B).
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

ORDER_DB_SECRET=$(aws secretsmanager get-secret-value --secret-id "${order_db_secret_arn}" --region "${aws_region}" --query SecretString --output text)
JWT_SECRET_JSON=$(aws secretsmanager get-secret-value --secret-id "${jwt_secret_arn}" --region "${aws_region}" --query SecretString --output text)

# Parse Database Credentials using jq
DB_USER_ORDER=$(echo "$ORDER_DB_SECRET" | jq -r '.DB_USER')
DB_PASS_ORDER=$(echo "$ORDER_DB_SECRET" | jq -r '.DB_PASSWORD')
DB_NAME_ORDER=$(echo "$ORDER_DB_SECRET" | jq -r '.DB_NAME')

JWT_KEY=$(echo "$JWT_SECRET_JSON" | jq -r '.JWT_SECRET')

# Run backend containers
echo "Starting backend microservice containers..."

# Order Service (Port 3003)
docker run -d \
  --name order-service \
  --restart always \
  -p 3003:3003 \
  -e PORT=3003 \
  -e ORDER_DB_HOST="${db_host}" \
  -e ORDER_DB_PORT=5432 \
  -e ORDER_DB_USER="$DB_USER_ORDER" \
  -e ORDER_DB_PASSWORD="$DB_PASS_ORDER" \
  -e ORDER_DB_NAME="$DB_NAME_ORDER" \
  -e JWT_SECRET="$JWT_KEY" \
  harshithasrinivas03/order-service

echo "Backend B containers started successfully."
