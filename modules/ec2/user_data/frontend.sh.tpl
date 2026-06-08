#!/bin/bash
# ==============================================================================
# File: modules/ec2/user_data/frontend.sh.tpl
# Description: User-data script for Frontend EC2 instance.
# Concepts: Bootstrapping, Docker container, Nginx dynamic config.
# ==============================================================================

# Exit immediately if a command exits with a non-zero status
set -e

# Update packages and install Docker
yum update -y
yum install -y docker

# Start and enable Docker service
systemctl start docker
systemctl enable docker

# Pull and run the frontend docker image
# Frontend listens on port 80 inside the container, proxying to host port 3000
docker run -d \
  --name frontend-service \
  --restart always \
  -p 3000:80 \
  harshithasrinivas03/frontend-service

# Install Nginx on host
yum install -y nginx

# Write the dynamic Nginx configuration
cat << 'EOF' > /etc/nginx/nginx.conf
${nginx_config}
EOF

# Start and enable Nginx service
systemctl start nginx
systemctl enable nginx
