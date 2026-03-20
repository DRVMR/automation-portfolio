#!/bin/bash
set -e

DOMAIN=${1:?Usage: ./setup.sh yourdomain.com your@email.com}
EMAIL=${2:?Usage: ./setup.sh yourdomain.com your@email.com}

echo "🚀 Setting up n8n for $DOMAIN"

# Install dependencies
apt-get update -qq && apt-get install -y docker.io docker-compose certbot python3-certbot-nginx nginx

# Generate secrets
N8N_KEY=$(openssl rand -hex 32)
PG_PASS=$(openssl rand -hex 24)

# Create .env
cat > .env << ENVEOF
DOMAIN=$DOMAIN
N8N_ENCRYPTION_KEY=$N8N_KEY
POSTGRES_USER=n8n
POSTGRES_PASSWORD=$PG_PASS
ENVEOF

# Setup nginx
cat > /etc/nginx/sites-available/n8n << NGINXEOF
server {
    listen 80;
    server_name $DOMAIN;
    location / {
        proxy_pass http://127.0.0.1:5678;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
NGINXEOF

ln -sf /etc/nginx/sites-available/n8n /etc/nginx/sites-enabled/
nginx -t && systemctl reload nginx

# SSL
certbot --nginx -d $DOMAIN --email $EMAIL --agree-tos --non-interactive

# Start n8n
docker-compose up -d

echo "✅ n8n is live at https://$DOMAIN"
echo "🔑 Save these credentials:"
echo "   Encryption key: $N8N_KEY"
echo "   DB password: $PG_PASS"
