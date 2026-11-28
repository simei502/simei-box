#!/bin/sh
# 把本仓库 channels/ 下的清单发布到路由器 /www，供电视端订阅
# 用法：sh scripts/apply-channels.sh [清单文件名]
#   默认发布 channels/iptv-tv.m3u 到 /www/iptv-tv.m3u
SRC_DIR="$(dirname "$0")/../channels"
FILE="${1:-iptv-tv.m3u}"
SRC="$SRC_DIR/$FILE"

[ -f "$SRC" ] || { echo "找不到 $SRC"; exit 1; }

mkdir -p /www
cp -f "$SRC" "/www/$FILE"
chmod 644 "/www/$FILE"

N=$(grep -c '^#EXTINF' "/www/$FILE" 2>/dev/null)
echo "已发布 /www/$FILE  共 $N 个频道"
echo ""
echo "电视端订阅地址：http://192.168.2.4/$FILE"
