#!/bin/bash
# n8n Backup Script
# Backs up workflows via n8n API + filesystem data to S3

set -euo pipefail

N8N_URL="${N8N_URL:-http://localhost:5678}"
N8N_API_KEY="${N8N_API_KEY:?Set N8N_API_KEY}"
BACKUP_DIR="${BACKUP_DIR:-/opt/n8n-backups}"
S3_BUCKET="${S3_BUCKET:-}"  # optional: rclone remote:bucket
TELEGRAM_TOKEN="${TELEGRAM_TOKEN:-}"
TELEGRAM_CHAT_ID="${TELEGRAM_CHAT_ID:-}"
RETENTION_DAYS="${RETENTION_DAYS:-30}"

DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_PATH="$BACKUP_DIR/$DATE"
mkdir -p "$BACKUP_PATH"

notify_telegram() {
    local msg="$1"
    [[ -z "$TELEGRAM_TOKEN" ]] && return
    curl -s -X POST "https://api.telegram.org/bot${TELEGRAM_TOKEN}/sendMessage" \
        -d "chat_id=${TELEGRAM_CHAT_ID}&text=${msg}" > /dev/null
}

echo "📦 Starting n8n backup: $DATE"

# Export all workflows via API
echo "→ Exporting workflows..."
curl -sf "${N8N_URL}/api/v1/workflows?limit=100" \
    -H "X-N8N-API-KEY: ${N8N_API_KEY}" \
    -o "$BACKUP_PATH/workflows.json" || { notify_telegram "❌ n8n backup FAILED: API error"; exit 1; }

WORKFLOW_COUNT=$(python3 -c "import json,sys; d=json.load(open('$BACKUP_PATH/workflows.json')); print(len(d.get('data',[])))" 2>/dev/null || echo "?")
echo "   Exported $WORKFLOW_COUNT workflows"

# Backup n8n data directory (credentials encrypted at rest)
if [[ -d "/home/node/.n8n" ]]; then
    echo "→ Archiving .n8n directory..."
    tar -czf "$BACKUP_PATH/n8n-data.tar.gz" -C /home/node .n8n 2>/dev/null || \
    tar -czf "$BACKUP_PATH/n8n-data.tar.gz" -C /root .n8n 2>/dev/null || true
fi

# Upload to S3 if configured
if [[ -n "$S3_BUCKET" ]] && command -v rclone &>/dev/null; then
    echo "→ Uploading to $S3_BUCKET..."
    rclone copy "$BACKUP_PATH" "${S3_BUCKET}/n8n-backups/${DATE}/" --quiet
fi

# Cleanup old backups
find "$BACKUP_DIR" -maxdepth 1 -type d -mtime +${RETENTION_DAYS} -exec rm -rf {} + 2>/dev/null || true

BACKUP_SIZE=$(du -sh "$BACKUP_PATH" | cut -f1)
echo "✅ Backup complete: $BACKUP_PATH ($BACKUP_SIZE)"
notify_telegram "✅ n8n backup OK | ${DATE} | ${WORKFLOW_COUNT} workflows | ${BACKUP_SIZE}"
