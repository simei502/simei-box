#!/bin/sh
# 安装 fix-nodedns.sh 的定时任务
# 用法：sh scripts/install-cron.sh
set -e
CRON=/etc/crontabs/root
mkdir -p /etc/crontabs
touch "$CRON"

add() {
  grep -qF "$1" "$CRON" 2>/dev/null || echo "$1" >> "$CRON"
}

# 订阅刷新（约 04:00）后定点巡检
add '2 4 * * * /usr/bin/dsh-fix-nodedns.sh'
add '5 4 * * * /usr/bin/dsh-fix-nodedns.sh'
add '10 4 * * * /usr/bin/dsh-fix-nodedns.sh'
# 常态兜底
add '*/5 * * * * /usr/bin/dsh-fix-nodedns.sh'

/etc/init.d/cron enable 2>/dev/null || true
/etc/init.d/cron restart 2>/dev/null || true

echo "=== crontab ==="
cat "$CRON"
