#!/bin/bash
# Add daily backup at 3:00 AM
CRON_JOB="0 3 * * * N8N_URL=http://localhost:5678 N8N_API_KEY=your_key /opt/n8n-backup/backup.sh >> /var/log/n8n-backup.log 2>&1"
(crontab -l 2>/dev/null; echo "$CRON_JOB") | crontab -
echo "✅ Cron job added"
