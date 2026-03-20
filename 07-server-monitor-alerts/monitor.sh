#!/bin/bash
# Server Health Monitor — Telegram Alerts
# cron: */5 * * * * /opt/monitor/monitor.sh

TELEGRAM_TOKEN="${TELEGRAM_TOKEN:?Set TELEGRAM_TOKEN}"
TELEGRAM_CHAT_ID="${TELEGRAM_CHAT_ID:?Set TELEGRAM_CHAT_ID}"
HOSTNAME=$(hostname)

# Thresholds
CPU_THRESHOLD=85
RAM_THRESHOLD=90
DISK_THRESHOLD=85

# Services to check (space-separated)
SERVICES="${SERVICES:-nginx docker}"

ALERTS=()

send_telegram() {
    curl -s -X POST "https://api.telegram.org/bot${TELEGRAM_TOKEN}/sendMessage" \
        -d "chat_id=${TELEGRAM_CHAT_ID}&text=$(python3 -c "import urllib.parse,sys; print(urllib.parse.quote(sys.argv[1]))" "$1")&parse_mode=HTML" > /dev/null
}

# CPU check
CPU=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1 | cut -d',' -f1 | xargs printf "%.0f")
[[ "${CPU:-0}" -gt $CPU_THRESHOLD ]] && ALERTS+=("🔥 <b>CPU HIGH:</b> ${CPU}% (>${CPU_THRESHOLD}%)")

# RAM check  
RAM=$(free | awk '/^Mem:/{printf "%.0f", $3/$2*100}')
[[ "${RAM:-0}" -gt $RAM_THRESHOLD ]] && ALERTS+=("💾 <b>RAM HIGH:</b> ${RAM}% (>${RAM_THRESHOLD}%)")

# Disk check
while IFS= read -r line; do
    USAGE=$(echo "$line" | awk '{print $5}' | tr -d '%')
    MOUNT=$(echo "$line" | awk '{print $6}')
    [[ "${USAGE:-0}" -gt $DISK_THRESHOLD ]] && ALERTS+=("💿 <b>DISK HIGH:</b> ${MOUNT} at ${USAGE}%")
done < <(df -h | grep -vE '^Filesystem|tmpfs|udev')

# Service check
for svc in $SERVICES; do
    if ! systemctl is-active --quiet "$svc" 2>/dev/null; then
        ALERTS+=("❌ <b>SERVICE DOWN:</b> $svc")
    fi
done

# Send alert if any
if [[ ${#ALERTS[@]} -gt 0 ]]; then
    MSG="🚨 <b>ALERT — ${HOSTNAME}</b>

$(printf '%s\n' "${ALERTS[@]}")

🕐 $(date '+%Y-%m-%d %H:%M UTC')"
    send_telegram "$MSG"
fi
