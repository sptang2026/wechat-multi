#!/bin/zsh
# 卸载微信多开副本（只删 App，不删聊天数据）
# 用法： ./uninstall.command        删除「微信」副本
#        ./uninstall.command all    删除所有副本（微信、微信2、微信3…）
#        NAME=工作微信 ./uninstall.command   删除自定义命名的副本

set -e
APPS_DIR="${APPS_DIR:-/Applications}"
BASE_NAME="${NAME:-微信}"
COUNT="${1:-1}"
PB=/usr/libexec/PlistBuddy

case "$BASE_NAME" in
  "") echo "NAME 不能为空"; exit 1 ;;
  */*) echo "NAME 里不能有斜杠：$BASE_NAME"; exit 1 ;;
esac
case "$COUNT" in
  all) ;;
  ''|*[!0-9]*) echo "参数应为 all 或正整数：$COUNT"; exit 1 ;;
esac

# 只删副本身份的 App，官方微信（com.tencent.xinWeChat）永不删除
remove_one() {
  local d="$1" id
  [ -d "$d" ] || return 0
  id=$($PB -c "Print :CFBundleIdentifier" "$d/Contents/Info.plist" 2>/dev/null || echo "")
  if [ "$id" = "com.tencent.xinWeChat" ]; then
    echo "  跳过 $d（Bundle ID 是官方微信，不删）"
    return 0
  fi
  local pid cmd
  for pid in $(pgrep -f "MacOS/WeChat$" 2>/dev/null); do
    cmd=$(ps -o command= -p "$pid" 2>/dev/null | awk '{print $1}')
    [ "$cmd" = "$d/Contents/MacOS/WeChat" ] && kill "$pid" 2>/dev/null || true
  done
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
