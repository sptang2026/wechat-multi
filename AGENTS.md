# AGENTS.md — 给 AI Agent 的安装指引

本仓库用于在 macOS 上为微信 4.x 生成**一个或多个独立副本**，让用户同时登录多个账号。
你的任务是：检查环境 → 安装 → 校验 → 向用户报告。

**仅支持 macOS。** Windows 上微信本身支持重复启动，不需要也不适用于本方案。

## 铁律

1. **绝不修改 `/Applications/WeChat.app`**。它是母本，只读使用。重签、换图标、改名都只针对新生成的副本。
2. **不要 sudo**。`/Applications` 对管理员可写；需要提权说明环境异常，停下来问用户。
3. **不要把微信二进制、dmg、生成出来的 .app 提交进本仓库**（版权 + GitHub 100MB 限制）。
4. 只做多开。用户若只想换图标，用 `--preset` / `--icon` / `--color` 重跑安装器，不要重装其它东西。

## 环境检查

```sh
sw_vers -productVersion                  # 需要 >= 12.0（实测 15.7.7）
ls -d /Applications/WeChat.app           # 必须存在
/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" /Applications/WeChat.app/Contents/Info.plist
```

## 安装

```sh
cd <repo>
./install.command --no-ask                        # 默认：App 名「微信」，青色渐变
./install.command --no-ask 2                      # 2 个副本（微信、微信2）
./install.command --no-ask --preset purple        # 七种任选：red orange yellow green cyan blue purple
./install.command --no-ask --icon original        # 微信原版绿
./install.command --no-ask --icon /path/a.png     # 自定义图
./install.command --no-ask --color "#FFB86B,#FF6B8A"
```

参数：

| 参数 | 作用 |
|---|---|
| 数字 | 副本数量，默认 1 |
| `--name <名>` | 副本基名，默认 `微信`；多开自动加序号（微信2、微信3） |
| `--preset red\|orange\|yellow\|green\|cyan\|blue\|purple` | 七种预置渐变，默认 cyan |
| `--icon original\|<path>` | 保留微信原版图标，或用自定义 `.icns`·`.png` |
| `--color "#c1,#c2"` | 两个十六进制色自动生成渐变（只给一个即单色） |
| `--no-ask` | 跳过交互式图标选择 |

交互模式下脚本会 `open` 色板（`assets/palette.png`），菜单为 1–7 七色、c 自定义、o 原版绿；Agent 场景一律加 `--no-ask`。
首次运行 1–2 分钟（复制约 700MB）。

### 安装前先问用户

除非用户已明确指定，安装前用一句话确认图标偏好。七种预置配色（红橙黄绿青蓝紫，青为青蓝渐变）见 `assets/palette.png`，可以直接发给用户看；
另外可选：**保留微信原版绿**（`--icon original`）、**用户自己的图**（`--icon /path/x.png`）、**任意两色**（`--color "#aabbcc,#ddeeff"`）。

## 校验（必须做）

```sh
# 1. 身份正确
/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "/Applications/微信.app/Contents/Info.plist"
# 期望：com.tencent.xinWeChat2

# 2. 签名有效
codesign --verify --verbose=1 "/Applications/微信.app"
# 期望：valid on disk / satisfies its Designated Requirement

# 3. 母本未被改动
codesign -dv --verbose=2 /Applications/WeChat.app 2>&1 | grep Authority
# 期望仍为 Apple Mac OS Application Signing（腾讯 Team ID 5A4RE8SF68）

# 4. 双实例共存（打开副本后）
pgrep -fl "MacOS/WeChat$"
# 期望两行：/Applications/WeChat.app 与 /Applications/微信.app
```

## 常见故障

| 现象 | 原因 | 处理 |
|---|---|---|
| 双击无反应 / spawn failed（POSIX 153） | 保留了 App Sandbox 授权，ad-hoc 签名下 launchd 拒绝启动 | 确认重签带了 `assets/entitlements.plist`（已剔除 `com.apple.security.app-sandbox`） |
| 「无法验证开发者」 | ad-hoc 无法公证，属预期 | 右键 → 打开，一次即可 |
| 副本闪退 | 微信大版本升级后签名基线变化 | 重跑 `./install.command`，数据保留 |
| 公众号文章空白 / 小程序打不开 | 主 App 去沙盒后，仍带沙盒的 WeChatAppEx / WeChatHelper 子进程在 `libsecinit_appsandbox` 崩溃 | 必须用 `codesign --deep` 深签（本仓库脚本已默认深签）；老版本产物重跑一次安装器 |
| 两个窗口互相顶号 | 用了同一个 Bundle ID | 检查副本 `CFBundleIdentifier` 是否为 `xinWeChat2`、`xinWeChat3`… |
| 误删了官方微信 | 不该发生 | 从 App Store / mac.weixin.qq.com 重装；聊天数据在 `com.tencent.xinWeChat` 容器里，不会丢 |

## 报告给用户的内容

- 生成了哪些 App（名字、路径）、各自的 Bundle ID、数据目录
- 官方微信未被改动的证据（签名 Authority 仍是 Apple）
- 当前有几个微信进程在跑
- 微信升级后需要重跑哪个命令；卸载用 `./uninstall.command all`
