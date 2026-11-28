#!/bin/sh
# simei-box 一键安装器（含离线包）
#
# 用法（路由器上，root）：
#   sh install.sh                优先用本地离线包安装；无包则走上游在线安装
#   sh install.sh --online       强制走上游在线安装
#   sh install.sh --custom-only  只应用定制（Open-Box 已装）
#   sh install.sh --with-iptv    额外打通 IPTV 容器到宿主代理
#   sh install.sh --no-cron      不装定时任务
#
# 说明：Open-Box 面板本体是上游闭源二进制。本仓库打包的是官方 Release 原始产物
#      （vendor/pkgs/ 下的 app/kernel/geo），不做任何篡改；定制只体现在
#      配置、脚本与自愈逻辑上。详见 docs/known-issues.md。
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=/opt/open-box
OC=/usr/bin/dsh-fix-nodedns.sh
PKGS="$HERE/vendor/pkgs"
VER=v0.1.492

MODE=auto
WITH_IPTV=0
NO_CRON=0
for a in "$@"; do
  case "$a" in
    --online)      MODE=online ;;
    --offline)     MODE=offline ;;
    --custom-only) MODE=custom ;;
    --with-iptv)   WITH_IPTV=1 ;;
    --no-cron)     NO_CRON=1 ;;
    -h|--help)     sed -n '2,14p' "$0"; exit 0 ;;
    *) echo "未知参数: $a"; exit 1 ;;
  esac
done

[ "$(id -u)" = "0" ] || { echo "请用 root 运行"; exit 1; }

installed() { [ -x "$ROOT/bin/openbox-panel" ] && [ -f "$ROOT/openwrt/initd/openbox" ]; }

do_offline() {
  echo "== 离线安装（$VER）=="
  for k in app kernel geo; do
    f="$PKGS/open-box-$VER-linux-x64-$k.tar.gz"
    [ -f "$f" ] || { echo "缺少离线包: $f"; return 1; }
    echo "   解包 $k ..."
    tar xzf "$f" -C "$ROOT" || return 1
  done
  chmod +x "$ROOT"/bin/* 2>/dev/null || true
  chmod +x "$ROOT"/openwrt/bin/* 2>/dev/null || true
  chmod +x "$ROOT"/openwrt/bin/compat/node 2>/dev/null || true
  return 0
}

do_online() {
  echo "== 在线安装（上游安装器）=="
  sh "$HERE/vendor/install.sh"
}

setup_init() {
  echo "   铺装 init 脚本"
  for s in openbox openbox-panel; do
    src="$ROOT/openwrt/initd/$s"
    [ -f "$src" ] || continue
    cp -f "$src" "/etc/init.d/$s"
    chmod +x "/etc/init.d/$s"
    "/etc/init.d/$s" enable 2>/dev/null || true
  done
  [ -x "$ROOT/openwrt/bin/open-box" ] && ln -sf "$ROOT/openwrt/bin/open-box" /usr/bin/open-box
  # LuCI 文件（可选，失败不中断）
  if [ -d "$ROOT/openwrt/luci" ]; then
    ( cd "$ROOT/openwrt/luci" && tar cf - . ) 2>/dev/null | ( cd / && tar xf - ) 2>/dev/null || true
  fi
}

if [ "$MODE" != "custom" ]; then
  if installed && [ "$MODE" = "auto" ]; then
    echo "== Open-Box 已存在，跳过安装（要重装请加 --offline 或 --online）=="
  else
    mkdir -p "$ROOT"
    if [ "$MODE" = "online" ]; then
      do_online
    elif ls "$PKGS"/open-box-*-app.tar.gz >/dev/null 2>&1; then
      do_offline || { echo '离线安装失败，可改用 --online'; exit 1; }
      setup_init
    else
      echo '本地无离线包，改用在线安装'
      do_online
    fi
  fi
fi

echo ""
echo "== 应用定制 =="

echo "-- 1/4 节点 DNS 自愈 --"
cp -f "$HERE/customize/fix-nodedns.sh" "$OC"
chmod +x "$OC"
"$OC" || true
echo "   -> $OC"

echo "-- 2/4 定时任务 --"
if [ "$NO_CRON" = "1" ]; then echo "   已按 --no-cron 跳过"; else sh "$HERE/customize/install-cron.sh"; fi

echo "-- 3/4 频道清单 --"
mkdir -p /www
cp -f "$HERE/customize/iptv-tv.m3u" /www/iptv-tv.m3u
chmod 644 /www/iptv-tv.m3u
echo "   -> /www/iptv-tv.m3u（$(grep -c '^#EXTINF' /www/iptv-tv.m3u) 个频道）"
echo "   电视端订阅：http://192.168.2.4/iptv-tv.m3u"

echo "-- 4/4 IPTV 容器代理 --"
if [ "$WITH_IPTV" = "1" ]; then sh "$HERE/customize/iptv-proxy.sh"; else echo "   已跳过（需要时加 --with-iptv）"; fi

if [ "$MODE" != "custom" ]; then
  echo ""
  echo "== 启动服务 =="
  /etc/init.d/openbox-panel restart 2>/dev/null || /etc/init.d/openbox-panel start 2>/dev/null || true
  sleep 3
  "$ROOT/openwrt/bin/open-box" restart 2>/dev/null || /etc/init.d/openbox restart 2>/dev/null || true
fi

echo ""
echo "完成。面板：http://192.168.2.4:3036    排查手册：$HERE/docs/known-issues.md"
