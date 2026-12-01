#!/bin/zsh
# -*- coding: utf-8 -*-
#
# macOS 微信多开安装器（微信 4.x）
#
# 从本机已安装的微信「另存」出独立副本，改 Bundle ID、换图标、本地重签，
# 让系统把它当成另一个应用，从而同时登录多个账号。
# 官方 /Applications/WeChat.app 只作为母本被读取，全程不修改。
#
# 用法：
#   ./install.command                            装 1 个副本，App 名叫「微信」，青色图标
#   ./install.command 2                          装 2 个副本（微信、微信2）
#   ./install.command --preset red|orange|yellow|green|cyan|blue|purple
#                                                七种渐变任选（默认 cyan 青蓝）
#   ./install.command --icon original            保留微信原版绿色图标
#   ./install.command --icon ~/Desktop/my.png    用自己的图标（1024 方图或 .icns）
#   ./install.command --color "#FFB86B,#FF6B8A"  按两个颜色生成渐变图标
#   ./install.command --name 工作微信              自定义 App 名（多开时自动加序号）
#
# 环境变量：
#   WECHAT_SRC            微信来源，默认 /Applications/WeChat.app
#   APPS_DIR              输出目录，默认 /Applications
#   WECHAT_SKIP_LAUNCH=1  安装后不自动启动
#   WECHAT_NONINTERACTIVE=1  不弹图标选择（Agent / CI 用）

set -e

HERE="${0:A:h}"
SRC="${WECHAT_SRC:-/Applications/WeChat.app}"
APPS_DIR="${APPS_DIR:-/Applications}"
PB=/usr/libexec/PlistBuddy
ENT="$HERE/assets/entitlements.plist"

COUNT=1
BASE_NAME="微信"
PRESET="cyan"
ICON_MODE=""
COLOR_PAIR=""
INTERACTIVE=0

[ -t 0 ] && [ "${WECHAT_NONINTERACTIVE:-0}" != "1" ] && INTERACTIVE=1

while [ $# -gt 0 ]; do
  case "$1" in
    --preset|-p) PRESET="$2"; shift 2 ;;
    --icon|-i)   ICON_MODE="$2"; shift 2 ;;
    --color|-c)  COLOR_PAIR="$2"; shift 2 ;;
    --name|-n)   BASE_NAME="$2"; shift 2 ;;
    --no-ask)    INTERACTIVE=0; shift ;;
    --help|-h)
      sed -n '3,22p' "$0" | sed 's/^# \{0,1\}//'
      exit 0 ;;
    [0-9]*) COUNT="$1"; shift ;;
    *) echo "未知参数：$1（用 --help 看用法）"; exit 1 ;;
  esac
done

case "$COUNT" in
  ''|*[!0-9]*) echo "副本数量必须是正整数：$COUNT"; exit 1 ;;
esac
[ "$COUNT" -ge 1 ] || { echo "副本数量至少为 1"; exit 1; }

case "$BASE_NAME" in
  "") echo "App 名不能为空"; exit 1 ;;
  */*) echo "App 名里不能有斜杠：$BASE_NAME"; exit 1 ;;
esac

if [ -n "$COLOR_PAIR" ]; then
  case "$COLOR_PAIR" in
    \#*\,\#*) ;;
    *) echo "颜色格式应为 #RRGGBB,#RRGGBB（例如 \"#45D2A5,#6A7FE6\"）"; exit 1 ;;
  esac
fi

if [ ! -d "$SRC" ]; then
  echo "找不到微信：$SRC"
  echo "请先从 https://mac.weixin.qq.com 或 App Store 安装微信。"
  exit 1
fi

if [ ! -w "$APPS_DIR" ]; then
  echo "没有写入权限：$APPS_DIR"
  echo "请确认当前用户是管理员，或用 APPS_DIR 指定别的目录。"
  exit 1
fi

TMP_ICON_DIR=$(mktemp -d)

make_icns_from_png() {   # $1=png  $2=输出 icns
  local png="$1" out="$2" set="$TMP_ICON_DIR/iconset.iconset"
  rm -rf "$set"; mkdir -p "$set"
  sips -Z 16   "$png" --out "$set/icon_16x16.png"      >/dev/null
  sips -Z 32   "$png" --out "$set/icon_16x16@2x.png"   >/dev/null
  sips -Z 32   "$png" --out "$set/icon_32x32.png"      >/dev/null
  sips -Z 64   "$png" --out "$set/icon_32x32@2x.png"   >/dev/null
  sips -Z 128  "$png" --out "$set/icon_128x128.png"    >/dev/null
  sips -Z 256  "$png" --out "$set/icon_128x128@2x.png" >/dev/null
  sips -Z 256  "$png" --out "$set/icon_256x256.png"    >/dev/null
  sips -Z 512  "$png" --out "$set/icon_256x256@2x.png" >/dev/null
  sips -Z 512  "$png" --out "$set/icon_512x512.png"    >/dev/null
  sips -Z 1024 "$png" --out "$set/icon_512x512@2x.png" >/dev/null
  iconutil -c icns "$set" -o "$out"
}

# ---------- 选图标（终端里会先给你看色板） ----------
if [ "$INTERACTIVE" = "1" ] && [ -z "$COLOR_PAIR" ] && [ -z "$ICON_MODE" ]; then
  echo "图标配色："
  echo "  1) 红   2) 橙   3) 黄   4) 绿   5) 青（默认）   6) 蓝   7) 紫"
  echo "  c) 自定义颜色   o) 保留微信原版绿色"
  open "$HERE/assets/palette.png" 2>/dev/null || true
  echo "  （色板图已经打开，看完关掉即可）"
  printf "选择 [5]: "
  read -r ANS || true
  case "$ANS" in
    1) PRESET="red" ;;
    2) PRESET="orange" ;;
    3) PRESET="yellow" ;;
    4) PRESET="green" ;;
    5|"") PRESET="cyan" ;;
    6) PRESET="blue" ;;
    7) PRESET="purple" ;;
    c|C) printf "输入两个十六进制颜色，用逗号分隔（例 #45D2A5,#6A7FE6）："
         read -r COLOR_PAIR ;;
    o|O) ICON_MODE="original" ;;
    *) PRESET="cyan" ;;
  esac
fi

prepare_icon() {
  if [ -n "$COLOR_PAIR" ]; then
    local c1="${COLOR_PAIR%%,*}" c2="${COLOR_PAIR##*,}"
    [ "$c1" = "$COLOR_PAIR" ] && c2="$c1"
    echo "→ 按颜色生成图标：$c1 → $c2"
    if osascript -l JavaScript "$HERE/assets/make-icon.js" \
        "$TMP_ICON_DIR/gen.png" "$c1" "$c2" \
        "$HERE/assets/shadow.png" "$HERE/assets/bubbles.png" 2>/dev/null; then
      make_icns_from_png "$TMP_ICON_DIR/gen.png" "$TMP_ICON_DIR/gen.icns"
      ICNS="$TMP_ICON_DIR/gen.icns"
    else
      echo "  颜色生成失败，改用预置配色 $PRESET"
      ICNS="$HERE/assets/icons/$PRESET.icns"
    fi
    return
  fi

  case "$ICON_MODE" in
    "")           ICNS="$HERE/assets/icons/$PRESET.icns"
                  if [ ! -f "$ICNS" ]; then
                    echo "没有这个配色：$PRESET（可选 red orange yellow green cyan blue purple）"
                    exit 1
                  fi ;;
    original|none) ICNS="" ;;
    *.icns) ICNS="$ICON_MODE" ;;
    *.png|*.jpg|*.jpeg)
      echo "→ 转换自定义图标：$ICON_MODE"
      make_icns_from_png "$ICON_MODE" "$TMP_ICON_DIR/custom.icns"
      ICNS="$TMP_ICON_DIR/custom.icns" ;;
    *) echo "不认识的图标参数：$ICON_MODE"; exit 1 ;;
  esac
}

prepare_icon
if [ -n "$ICNS" ] && [ ! -f "$ICNS" ]; then
  echo "图标文件不存在：$ICNS"; exit 1
fi

WX_VER=$($PB -c "Print :CFBundleShortVersionString" "$SRC/Contents/Info.plist" 2>/dev/null || echo "unknown")
echo "来源微信版本：$WX_VER"
echo "将创建 $COUNT 个副本到 $APPS_DIR（App 名：$BASE_NAME）"
echo ""

# 精确关闭某个路径的微信实例（避免 pkill 正则误杀）
stop_instance() {
  local exe="$1" pid cmd
  for pid in $(pgrep -f "MacOS/WeChat$" 2>/dev/null); do
    cmd=$(ps -o command= -p "$pid" 2>/dev/null | awk '{print $1}')
    [ "$cmd" = "$exe" ] && kill "$pid" 2>/dev/null || true
  done
}

# 防护：绝不覆盖/删除官方微信本体
guard_target() {
  local dest="$1"
  if [ "$(cd "$(dirname "$dest")" 2>/dev/null && pwd)/$(basename "$dest")" = "$SRC" ]; then
    echo "拒绝操作：目标就是官方微信本体 $SRC"
    exit 1
  fi
  if [ -d "$dest" ]; then
    local existing
    existing=$($PB -c "Print :CFBundleIdentifier" "$dest/Contents/Info.plist" 2>/dev/null || echo "")
    if [ "$existing" = "com.tencent.xinWeChat" ]; then
      echo "拒绝操作：$dest 的 Bundle ID 是官方微信，删除会毁掉你自己的微信。"
      echo "换一个 --name，或先手动把它移走。"
      exit 1
    fi
  fi
}

build_one() {
  local n=$1 name dest bid
  if [ "$n" -eq 1 ]; then name="$BASE_NAME"; else name="$BASE_NAME$n"; fi
  dest="$APPS_DIR/$name.app"
  bid="com.tencent.xinWeChat$((n + 1))"

  guard_target "$dest"

  echo "→ [$name] 关闭旧实例"
  stop_instance "$dest/Contents/MacOS/WeChat"
  sleep 1

  echo "→ [$name] 从 $SRC 复制出独立副本（母本不改动，约 700MB）"
  rm -rf "$dest"
  ditto "$SRC" "$dest"

  echo "→ [$name] 写入身份：$bid"
  $PB -c "Set :CFBundleIdentifier $bid" "$dest/Contents/Info.plist"
  $PB -c "Set :CFBundleName $name" "$dest/Contents/Info.plist"
  $PB -c "Set :CFBundleDisplayName $name" "$dest/Contents/Info.plist"
  $PB -c "Delete :CFBundleIconName" "$dest/Contents/Info.plist" 2>/dev/null || true

  if [ -n "$ICNS" ]; then
    cp "$ICNS" "$dest/Contents/Resources/AppIcon.icns"
  fi

  rm -f "$dest/Icon"$'\r' "$dest/Icon"
  xattr -cr "$dest"

  echo "→ [$name] 本地重签（深签：主程序和 WeChatAppEx 等子进程都去掉沙盒，否则公众号文章会空白）"
  if [ -f "$ENT" ]; then
    codesign --force --deep --sign - --entitlements "$ENT" "$dest"
  else
    codesign --force --deep --sign - "$dest"
  fi
  codesign --verify "$dest" >/dev/null 2>&1 || { echo "签名校验失败：$dest"; exit 1; }

  echo "   ✓ $dest"
  echo "   ✓ 数据目录：~/Library/Containers/$bid/"
  echo ""

  if [ "${WECHAT_SKIP_LAUNCH:-0}" != "1" ]; then
    open "$dest"
  fi
}

for i in $(seq 1 "$COUNT"); do
  build_one "$i"
done

rm -rf "$TMP_ICON_DIR"

echo "完成。官方微信（$SRC）未做任何改动，可与副本同时登录不同账号。"
echo "微信升级后重新运行本脚本即可，聊天数据保留在各自的容器目录中。"
