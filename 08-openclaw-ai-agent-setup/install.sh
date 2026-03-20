#!/bin/bash
# OpenClaw AI Agent — Production Install Script
set -e

DOMAIN=${1:?Usage: ./install.sh domain.com email@example.com tg_bot_token anthropic_api_key}
EMAIL=${2:?}
TG_TOKEN=${3:?}
ANTHROPIC_KEY=${4:?}

echo "🤖 Installing OpenClaw AI Agent..."

# Node.js 22
curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
apt-get install -y nodejs

# Install OpenClaw
npm install -g openclaw

# Create workspace
mkdir -p /opt/openclaw-agent/workspace
cd /opt/openclaw-agent

# Configure
openclaw configure --non-interactive \
    --anthropic-key "$ANTHROPIC_KEY" \
    --workspace /opt/openclaw-agent/workspace

# Setup Telegram channel
openclaw channels add telegram --token "$TG_TOKEN"

# Install as systemd service
openclaw gateway install --port 18789

# Nginx reverse proxy (optional — for webhooks)
cat > /etc/nginx/sites-available/openclaw << NGINXEOF
server {
    listen 80;
    server_name $DOMAIN;
    location /webhook/ {
        proxy_pass http://127.0.0.1:18789;
        proxy_set_header Host \$host;
    }
}
NGINXEOF

ln -sf /etc/nginx/sites-available/openclaw /etc/nginx/sites-enabled/
certbot --nginx -d $DOMAIN --email $EMAIL --agree-tos -n
nginx -t && systemctl reload nginx

systemctl enable openclaw-gateway
systemctl start openclaw-gateway

echo "✅ OpenClaw AI Agent is running!"
echo "   Talk to your agent via Telegram: @your_bot"
