#!/bin/sh
# simei-box 一键安装命令（在路由器上执行）
#
#   sh -c "$(curl -fsSL https://raw.githubusercontent.com/simei502/simei-box/main/get.sh)"
#
# 可带参数（会原样传给 install.sh）：
#   ... | sh -s -- --custom-only
#   ... | sh -s -- --with-iptv
#
# 作用：把 simei-box 下载到 /opt/simei-box 并执行安装。
# 已经装过就相当于原地更新。
set -e

REPO=simei502/simei-box
BRANCH=main
TARBALL="https://codeload.github.com/$REPO/tar.gz/refs/heads/$BRANCH"
DEST=/opt/simei-box
TMP=/tmp/simei-box-dl

echo "== simei-box 引导安装 =="

command -v curl >/dev/null 2>&1 || { echo "缺少 curl"; exit 1; }
command -v tar  >/dev/null 2>&1 || { echo "缺少 tar"; exit 1; }

mkdir -p "$TMP"
rm -rf "$TMP"/*
: > "$TMP/archive.tgz"

echo "   下载仓库（约 32MB，视网络 1-5 分钟）..."
if ! curl -fL --max-time 900 --retry 2 -o "$TMP/archive.tgz" "$TARBALL"; then
  echo "   下载失败。检查："
  echo "   - 路由器能否访问 github.com / codeload.github.com"
  echo "   - 可先给路由器配好代理后重试"
  exit 1
fi
echo "   下载完成：$(wc -c < "$TMP/archive.tgz") 字节"

echo "   解包..."
tar xzf "$TMP/archive.tgz" -C "$TMP" || { echo "   解包失败"; exit 1; }
SRC=$(find "$TMP" -mindepth 1 -maxdepth 1 -type d | head -1)
[ -n "$SRC" ] || { echo "   解包后找不到目录"; exit 1; }

mkdir -p "$DEST"
cp -rf "$SRC"/. "$DEST"/
chmod +x "$DEST/install.sh" "$DEST/sync-upstream.sh" 2>/dev/null || true
chmod +x "$DEST"/customize/*.sh 2>/dev/null || true
echo "   已就位：$DEST（$(find "$DEST" -type f | wc -l) 个文件）"

echo ""
if [ -f "$DEST/install.sh" ]; then
  sh "$DEST/install.sh" "$@"
else
  echo "install.sh 不存在，安装中止"
  exit 1
fi
