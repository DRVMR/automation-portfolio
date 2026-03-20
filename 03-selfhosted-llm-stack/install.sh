#!/bin/bash
set -e

DOMAIN=${1:?Usage: ./install.sh yourdomain.com}
SECRET=$(openssl rand -hex 32)

echo "WEBUI_SECRET_KEY=$SECRET" > .env

docker-compose up -d

# Pull default model
echo "⏳ Pulling llama3.2 (this takes a few minutes)..."
docker exec $(docker-compose ps -q ollama) ollama pull llama3.2

echo "✅ Done! Access at http://localhost:3000"
echo "   Configure Nginx + SSL for production use."
