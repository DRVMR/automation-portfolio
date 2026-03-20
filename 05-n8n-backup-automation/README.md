# n8n Workflow Backup Automation

> ⚠️ NDA: Used in production for 3 client environments.

Automated backup of n8n workflows + credentials + execution data to S3-compatible storage.
Runs via cron daily, keeps 30 days of history, sends Telegram alert on failure.

**Stack:** Bash · n8n API · rclone · Telegram Bot API  
**Result:** Zero data loss across all client instances since deployment.
