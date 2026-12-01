#!/bin/zsh
# 卸载微信多开副本（只删 App，不删聊天数据）
# 用法： ./uninstall.command        删除「微信」副本
#        ./uninstall.command all    删除所有副本（微信、微信2、微信3…）
#        NAME=工作微信 ./uninstall.command   删除自定义命名的副本

set -e
APPS_DIR="${APPS_DIR:-/Applications}"
BASE_NAME="${NAME:-微信}"
COUNT="${1:-1}"

remove_one() {
  local d="$1"
  [ -d "$d" ] || return 0
  pkill -f "$d/Contents/MacOS/WeChat" 2>/dev/null || true
  rm -rf "$d"
  echo "  已删除 $d"
}

if [ "$COUNT" = "all" ]; then
  echo "删除所有副本 App（数据保留）"
  remove_one "$APPS_DIR/$BASE_NAME.app"
  # 只匹配 微信2.app、微信3.app 这类带数字的副本，避免误删微信读书等
  for d in "$APPS_DIR/$BASE_NAME"<->.app(N); do
    remove_one "$d"
  done
else
  for i in $(seq 1 "$COUNT"); do
    if [ "$i" -eq 1 ]; then remove_one "$APPS_DIR/$BASE_NAME.app"; else remove_one "$APPS_DIR/$BASE_NAME$i.app"; fi
  done
fi

echo ""
echo "聊天数据、登录状态仍保存在："
ls -d ~/Library/Containers/com.tencent.xinWeChat[0-9]* 2>/dev/null || echo "  （暂无副本身份的数据目录）"
echo "如需彻底清除，手动删除对应的 com.tencent.xinWeChatN 目录即可。"
