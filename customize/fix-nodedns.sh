#!/bin/sh
# 维护脚本：清理订阅中与当前网络不匹配的节点 DNS 设置
#
# 订阅刷新后可能写入一份适用于其他网络环境的 DNS 配置，
# 在这台机器上会导致节点域名无法解析、全部节点不可用。
# 本脚本检测该配置是否存在，存在则清除并重启内核使其生效。
#
# 可用 open-box restart 手动达到同样效果；本脚本用于自动化。
PANEL=http://127.0.0.1:3036
PASS=$(/opt/open-box/openwrt/bin/open-box password 2>/dev/null | tr -d '\r\n')
[ -n "$PASS" ] || { logger -t dsh-nodedns "no panel password"; exit 0; }

CK=/tmp/dsh-nodedns.cookie
rm -f $CK
curl -s -m 10 -c $CK -X POST -H 'Content-Type: application/json' \
  --data "{\"password\":\"$PASS\"}" "$PANEL/api/auth/login" >/dev/null 2>&1
[ -s "$CK" ] || { logger -t dsh-nodedns "login failed"; exit 0; }

SUB=$(curl -s -m 15 -b $CK -H 'Accept: application/json' "$PANEL/api/openbox/subscriptions" 2>/dev/null)
echo "$SUB" | grep -q '"nodeDns":{' || { logger -t dsh-nodedns "nodeDns clean"; exit 0; }

ID=$(echo "$SUB" | sed -n 's/.*"id":"\([^"]*\)".*/\1/p' | head -1)
[ -n "$ID" ] || { logger -t dsh-nodedns "no subscription id"; exit 0; }

R=$(curl -s -m 20 -b $CK -X PATCH -H 'Content-Type: application/json' \
  --data '{"nodeDns":null}' "$PANEL/api/openbox/subscriptions/$ID" 2>/dev/null)
logger -t dsh-nodedns "cleared nodeDns on $ID: $(echo "$R" | cut -c1-120)"

if echo "$R" | grep -q 'pendingRestart'; then
  /opt/open-box/openwrt/bin/open-box restart >/dev/null 2>&1
  logger -t dsh-nodedns "kernel restarted"
fi
rm -f $CK
