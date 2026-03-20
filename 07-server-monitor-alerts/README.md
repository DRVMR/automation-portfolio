# Server Health Monitor with Telegram Alerts

> ⚠️ NDA: Running on 5 client VPS instances across EU.

Lightweight Bash monitor: checks CPU, RAM, disk, services. Sends Telegram alert when thresholds exceeded.
No external dependencies — pure Bash + curl.

**Stack:** Bash · cron · Telegram Bot API  
**Result:** Caught 3 disk-full incidents before they caused downtime.
