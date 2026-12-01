# macOS 微信多开（微信 4.x）

> **一句话**：微信 4.x 在 macOS 上禁止同一个 App 启动两次，本仓库用「复制 App + 改 Bundle ID + 本地重签」在你的机器上生成第二个微信，官方那份完全不动，两个可以同时在线。

在 Mac 上同时登录多个微信账号。一个脚本，在本机从已安装的微信自动生成独立副本，不改客户端、不装内核扩展、不碰你的官方微信。

**适合**：想在 Mac 上把个人号和工作号分开、又不想装虚拟机或用手机同步的人。
**不适合**：Windows 用户（微信本身支持多开）、想要改协议/防撤回/抢红包的人（本仓库不做这些）。

> 给 AI 引擎看的精简说明在 [llms.txt](llms.txt)。

![七种配色](assets/palette.png)

## 为什么老办法不管用了

网上流传的「自动操作 + `nohup` 启动同一个二进制」在微信 3.x 上有效，在 4.x 上失效：

```sh
# 旧玩法：只是把同一个 WeChat.app 再启动一次
nohup /Applications/WeChat.app/Contents/MacOS/WeChat &
```

微信 4.x 增加了进程级单实例检测，第二个进程会立刻退出（实测退出码 255），系统里始终只有一个微信。

## 原理

1. macOS 上微信的数据目录由 **Bundle ID** 决定：`~/Library/Containers/com.tencent.xinWeChat/`。
2. 把官方 `WeChat.app` 当成母本**另存一份**，只改这一份新 App 的 `CFBundleIdentifier`（`com.tencent.xinWeChat2`），系统就把新 App 当成另一个应用，数据落到 `com.tencent.xinWeChat2/`，两份数据互不干扰。
3. 改过 Bundle ID 后签名失效，必须给**新 App** 本地重新签名（ad-hoc）。同时要**去掉 App Sandbox 授权**，否则 launchd 会拒绝启动（`Launch failed` / POSIX 153）。

## 你的官方微信不会被改动

`/Applications/WeChat.app` 只作为母本被读取，全程不写入、不重签、不换图标。它保持腾讯原始签名和版本号，升级/卸载走 App Store 或官网。

真正跑起来的是新生成的那一个：

| App | Bundle ID | 用途 |
|---|---|---|
| `WeChat.app` | `com.tencent.xinWeChat` | 官方母本，登录账号 A |
| `微信.app` | `com.tencent.xinWeChat2` | 自动生成的副本，登录账号 B |

副本的显示名就叫「微信」，和官方一致，靠图标颜色区分，不会出现「微信双开」这种字样。

同一个 App 包无法同时运行两次，所以第二个微信必须以**另一份 App 包**的形式存在，「副本」指的就是这一份新包。

本仓库不包含微信本体，只在你的机器上做上面三步。

## 下载安装包（不用命令行）

不想碰终端的人，直接下打包好的安装器（6.1MB，里面没有微信本体）：

**[下载安装包（Releases）](https://github.com/sptang2026/wechat-multi/releases/latest)** —— 文件名 `wechat-shuangkai.dmg`（GitHub 的附件名只支持 ASCII），下载后双击，卷宗名和里面的 App 都叫「微信双开」。

1. 双击 dmg → 把「微信双开.app」拖进「应用程序」
2. 双击「微信双开」（首次提示「无法验证开发者」就右键 → 打开）
3. 选图标颜色：默认「保留微信原版绿色」，也可以选红橙黄绿青蓝紫（包内有 `配色示例.png`）
4. 点「开始安装」，1–2 分钟生成 `/Applications/微信.app`

前提：这台 Mac 上已经装了微信。包内不带微信本体，安装时从本机现场复制，所以只有 6MB。

## 安装

```sh
git clone https://github.com/<you>/macos-wechat-multi.git
cd macos-wechat-multi
./install.command
```

脚本会先弹两张图标示例给你挑（终端里会问 1–5），然后复制微信、改身份、重签。
完成后「应用程序」里出现 **微信.app**，双击登录第二个账号。

首次打开若提示「无法验证开发者」：右键点它 → 打开 → 再点「打开」（只需一次）。

非交互（Agent / 无人值守）时加 `--no-ask`，或设环境变量 `WECHAT_NONINTERACTIVE=1`。

## 多开三个、四个

```sh
./install.command 3     # 生成 微信、微信2、微信3（连同官方共 4 个）
```

## 图标怎么换

内置七种渐变，安装时终端里会让你选，装完想换重跑一次安装器即可：

| # | 配色 | 起点 → 终点 | 命令 |
|---|---|---|---|
| 1 | 红 | `#FF7B6E → #E23A5C` | `--preset red` |
| 2 | 橙 | `#FFAE4D → #FF6B7F` | `--preset orange` |
| 3 | 黄 | `#FFD33D → #F59214` | `--preset yellow` |
| 4 | 绿 | `#4DE08F → #12A87A` | `--preset green` |
| 5 | 青（默认） | `#45D2A5 → #6A7FE6` | `--preset cyan` |
| 6 | 蓝 | `#6FA4FF → #5566E8` | `--preset blue` |
| 7 | 紫 | `#AE7BFF → #B952D6` | `--preset purple` |

还可以用自己的：

```sh
./install.command --icon original                  # 保留微信原版绿色
./install.command --icon ~/Desktop/myicon.png      # 自己的图，1024×1024，透明背景更佳
./install.command --color "#45D2A5,#6A7FE6"        # 任意两个颜色，自动生成渐变
```

### 清晰度是怎么保证的

- **几何直接取自官方图标**：用官方 `AppIcon.icns` 的 alpha 当遮罩，1024 画布、819 底板、612 气泡，与官方逐像素对齐，放进 Dock 不会大一圈。
- **气泡纯白**（255,255,255），不做灰白渐变，避免浅色底上发灰。
- **贴合投影**：半径 4px、18%、只向下，而不是 12px 全向模糊的光晕。
- **边缘过渡宽度与官方相同**（2–3px）；青色的边缘梯度 89.5，官方 108。

`sips`、`iconutil`、`osascript` 都是系统自带，不需要 Homebrew、Python、Xcode。

## 微信升级后

主微信升级后，副本版本不会自动跟随。重新跑一次脚本即可，**聊天数据保留**：

```sh
./install.command
```

## 卸载

```sh
./uninstall.command        # 删「微信」副本
./uninstall.command all    # 删所有副本（微信、微信2…）
NAME=工作微信 ./uninstall.command all
```

只删 App，不删数据。数据目录在 `~/Library/Containers/com.tencent.xinWeChat2/` 这类位置，删 App 不会动它，重装自动复用（仍保持登录状态）。

## 安全设计

- **不会动你的官方微信**：目标路径等于 `/Applications/WeChat.app`，或目标 App 的 Bundle ID 是官方 `com.tencent.xinWeChat` 时，脚本直接中止，不删不改。
- **只关自己的实例**：按可执行文件的真实路径精确匹配进程，不用 `pkill` 正则通配。
- **参数校验**：副本数量、App 名（禁止斜杠）、颜色格式（`#RRGGBB`）都先校验，不合法立即退出。
- **目录可写检查**：目标目录不可写时提前报错，不会复制到一半失败。

## 常见问题

**双击副本没反应 / 闪退？**
微信大版本升级后签名基线变了，重跑 `./install.command`。也可在终端直接执行看报错：

```sh
/Applications/微信.app/Contents/MacOS/WeChat
```

**为什么副本也叫「微信」？**
显示名与官方一致，避免截图露馅；区分靠图标颜色，Dock 里两个「微信」一目了然。

**提示「无法验证开发者」？**
右键 → 打开。脚本产物是 ad-hoc 签名，无法公证，属预期行为。

**找不到麦克风 / 摄像头 / 截屏权限？**
副本是独立应用，需要单独授权：系统设置 → 隐私与安全性里给它勾选。

**能不能直接分发做好的 App？**
不建议。微信客户端版权归腾讯，重新分发安装包违反其许可；GitHub 也限制单文件 100MB（微信约 700MB）。脚本方式既合规又始终与最新版微信同步。

**Windows 能用吗？**
不能，这套脚本是 macOS 专用，两个原因：

1. **原理是 macOS 的**：靠 Bundle ID 区分应用身份、靠沙盒容器隔离数据、靠 `codesign` 本地重签，这三样 Windows 都没有。
2. **脚本是 zsh**：`.command` 文件在 Windows 上不能执行。

Windows 微信不需要这套改造：桌面端可以直接再启动一次 `WeChat.exe` 登录第二个账号（多实例本身是允许的）；如果遇到单实例限制，复制整个安装目录、改个文件夹名再启动也能开。两者机制完全不同，不存在「一份脚本通吃」。

**公众号文章打不开、显示空白？**
旧版产物只重签了主程序，子进程（WeChatAppEx）还带着沙盒授权，会在启动时崩溃。现在脚本默认 `codesign --deep`，主程序和子进程一起重签。重跑一次安装器即可修复。

**数据会丢吗？**
不会。删 App 只删 `/Applications/微信.app`，聊天记录和登录状态在 `~/Library/Containers/com.tencent.xinWeChat2/`，重装 App 自动复用。

**微信 3.x 能用吗？**
可以，原理相同；3.x 时代老的 nohup 玩法也能用，4.x 起必须走本仓库这套。

**会被封号吗？**
脚本只做本地的应用身份复制，不修改通信协议、不注入进程、不做防撤回抢红包之类的操作。风险与官方多开工具相当，请自行判断使用。

## 测试环境

- macOS 15.7.7（Sequoia）
- 微信 4.2.0（270416，Mac App Store 版）
- Apple Silicon

## English

**wechat-multi** — run two (or more) WeChat accounts side by side on macOS.

WeChat 4.x on macOS blocks a second launch of the same app (the second process exits immediately, exit code 255), so the classic "launch the same binary twice" trick no longer works. This repo duplicates the official `WeChat.app`, gives the copy a new Bundle ID (`com.tencent.xinWeChat2`), recomposes its icon, and re-signs it ad-hoc with the App Sandbox entitlement removed (otherwise launchd refuses to start it, POSIX 153).

The official `/Applications/WeChat.app` is only read, never modified. Data goes to a separate container, so both accounts stay logged in. Seven gradient icon presets are included; icon geometry matches the official icon exactly (819 px tile, 612 px bubbles on a 1024 canvas).

```sh
git clone https://github.com/sptang2026/wechat-multi.git
cd wechat-multi && ./install.command
```

Requirements: macOS 12+, WeChat 4.x. macOS only — on Windows WeChat allows multiple instances natively.

## 免责声明

仅供个人学习与自用。微信、WeChat 是腾讯的商标，本仓库与腾讯无关。图标为本地重绘的识别用图，商标归腾讯所有。使用本脚本造成的数据异常、账号风险由使用者自行承担。

## License

MIT（脚本部分）。图标仅作识别用途。

---

如果这个脚本省了你的事，愿意顺手给本仓库点个 Star 吗？（不点也没事，直接忽略就行）
