#!/bin/sh
# 从上游 Open-Box 拉取安装器脚本（可选：同时下载最新 Release 包）
# 用法：
#   sh sync-upstream.sh          只更新 vendor/*.sh
#   sh sync-upstream.sh --pkgs   同时下载最新 Release 的 app/kernel/geo
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=liandu2024/Open-Box
BRANCH=main
API=https://api.github.com/repos/$REPO
RAW=https://raw.githubusercontent.com/$REPO/$BRANCH

echo "== 同步安装器脚本 =="
for f in install.sh update.sh uninstall.sh; do
  if curl -fsSL --max-time 60 -o "$HERE/vendor/$f" "$RAW/scripts/$f"; then
    echo "  OK   vendor/$f  ($(wc -c < "$HERE/vendor/$f") 字节)"
  else
    echo "  FAIL vendor/$f（保留原文件）"
  fi
done

if [ "$1" = "--pkgs" ]; then
  echo ""
  echo "== 查询最新版本 =="
  TAG=$(curl -fsSL --max-time 40 "$API/releases/latest" 2>/dev/null \
        | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -1)
  [ -n "$TAG" ] || { echo "  取版本失败（可能被限流），跳过"; exit 0; }
  echo "  最新: $TAG"

  mkdir -p "$HERE/vendor/pkgs"
  ARCH=linux-x64
  for k in app kernel geo; do
    f="open-box-$TAG-$ARCH-$k.tar.gz"
    url="https://github.com/$REPO/releases/download/$TAG/$f"
    if curl -fL --max-time 600 -o "$HERE/vendor/pkgs/$f" "$url"; then
      echo "  OK   $f  ($(wc -c < "$HERE/vendor/pkgs/$f") 字节)"
    else
      echo "  FAIL $f"
    fi
  done
  echo ""
  echo "提示：更新了包版本后，记得把 install.sh 里的 VER= 改成 $TAG"
fi

echo ""
echo "完成。"
