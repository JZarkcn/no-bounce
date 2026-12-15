<p align="center">
  <img src="Resources/AppIcon.png" width="128" alt="静坞 No Bounce 图标">
</p>

<h1 align="center">静坞 No Bounce</h1>

<p align="center">
  专注时，让 Dock 图标别再跳。菜单栏点一下就切换。<br>
  <a href="README.md">English</a> · <a href="README.ja.md">日本語</a>
</p>

<p align="center">
  <img src="docs/promo/no-bounce-demo-zh.gif" width="720" alt="静坞演示：写代码和共享屏幕时 Dock 图标一直跳，点一下切到专注就不跳了">
</p>

## 它做什么

App 想引起你注意时，macOS 会让它的 Dock 图标一直跳，直到你去看。静坞在你工作时把跳动关掉，工作完再打开。

- **菜单栏显示当前模式：** 🌙 **专注**，图标不跳；🔔 **自由**，系统默认行为。
- **按时间表切换：** 选星期几和起止时间，比如工作日 9:00–18:00，也支持跨午夜。
- **跟着“勿扰模式”切换（macOS 26+）：** 在“快捷指令”里设一次自动化，开关专注模式时静坞自动跟着切换。App 里有一步步的说明。
- **URL 命令：** `open nobounce://on`、`off`、`toggle`、`settings`，可以在终端、Raycast、Alfred、快捷指令里用。
- **不打扰：** 没有 Dock 图标，不进 ⌘Tab，不联网，不收集任何数据。
- **中文、英文、日文：** 默认跟随系统语言，可以在设置里改。所有句子都在一张对照表里，加一种语言就是加一列（见[多语言](#多语言)）。

红色角标和通知照常出现，只是图标不再跳。

## 安装

1. 从 [Releases](../../releases) 下载 `NoBounce-<版本>.dmg`，把 **No Bounce** 拖到“应用程序”。
2. 第一次打开时，macOS 会提示无法验证这个 App，因为静坞用的是免费的 Apple 开发者账号签名，不是付费的 Developer ID，没有经过苹果公证。点“完成”，然后打开 **系统设置 → 隐私与安全性**，滚到最下面点 **仍要打开**。只需要放行这一次。DMG 里的 `安装指南.html` 有带图的步骤。

   会用终端的话，这一行效果一样：

   ```bash
   xattr -dr com.apple.quarantine "/Applications/No Bounce.app"
   ```

需要 macOS 13 或更高版本，同时支持 Apple 芯片和 Intel。

## 原理

没有黑科技。静坞改的是 macOS 至少从 2009 年就有的一个 Dock 设置，然后重启 Dock 让它生效：

```bash
defaults write com.apple.dock no-bouncing -bool true   # 专注
defaults delete com.apple.dock no-bouncing             # 自由
killall Dock                                           # 系统会立刻重新启动 Dock
```

所以：

- **切换时 Dock 会闪一下，约 1 秒。** 打开的窗口和桌面空间不受影响，打开着的启动台或调度中心会被关掉。
- **切回自由模式时会删除这个设置**，而不是写成 `false`，让 Mac 回到真正的默认状态。
- **以 Dock 的设置为准。** 你在终端里手动改过，菜单栏 5 秒内会跟上。
- **专注模式默认也会关掉打开 App 时的跳动**（`launchanim`）。不想关的话，可以在菜单或设置里取消。

`no-bouncing` 不是 Apple 公开文档里的设置。它已经稳定用了很多年，但以后的 macOS 有可能改掉它。

## 设置

| 通用 | 时间表 | 专注联动 |
|---|---|---|
| <img src="docs/screenshots/zh/settings-general.png" width="260" alt="通用设置"> | <img src="docs/screenshots/zh/settings-schedule.png" width="260" alt="时间表设置"> | <img src="docs/screenshots/zh/settings-focus.png" width="260" alt="专注联动设置"> |

## 从源码构建

需要 Xcode 16 或更新。用 Xcode 打开 `NoBounce.xcodeproj` 点运行，或者在终端：

```bash
git clone <本仓库地址> && cd <仓库文件夹>
scripts/build-app.sh            # 生成 "build/No Bounce.app"（Release，通用）和 NoBounce.zip
scripts/build-app.sh --install  # 同时复制到“应用程序”并打开
```

工程里填的是作者的免费开发者团队。换成你自己的：`TEAM=<你的团队 ID> scripts/build-app.sh`；没有账号就 `TEAM=- scripts/build-app.sh`，只在本机签名。在 Xcode 里改：Signing & Capabilities 选你的团队。

打 DMG 安装包：

```bash
python3 -m venv .venv-dmg && .venv-dmg/bin/pip install dmgbuild   # 只需一次
scripts/build-app.sh && DMGBUILD=.venv-dmg/bin/dmgbuild scripts/build-dmg.sh
```

DMG 窗口的背景图和示意图由 `scripts/make-dmg-art.swift` 生成，文字在那里改；图标位置在 `scripts/dmg-settings.py`，两处坐标要一致。

整个 App 约 1000 行 Swift，没有第三方依赖。Debug 版可以把每个窗口渲染成 PNG：`"No Bounce.app/Contents/MacOS/NoBounce" --snapshot <目录> -AppleLanguages "(ja)"`。

不装 App 也可以用命令行版：`scripts/nobounce.sh on|off|status`。

## 多语言

App 里的每一句话都是 [`Localization/Strings.csv`](Localization/Strings.csv) 里的一行：编号、出现在哪里的说明，然后每种语言一列。[`Localization/Terms.csv`](Localization/Terms.csv) 是术语表，固定关键词的译法（专注 = Focus = 集中，勿扰 = Do Not Disturb = おやすみモード……），句子里的译法和术语表不一致时检查会报错。两张表都可以用 Numbers 或 Excel 打开编辑（存成 UTF-8 CSV）。

1. 在两张表最右边各加一列，列名写语言代码（`ko` 韩文、`fr` 法文、`de` 德文、`zh-Hant` 繁体中文……），逐行填好。没填的格子显示英文。
2. 把语言代码加到 `Resources/Info.plist` 的 `CFBundleLocalizations`、Xcode 工程的 `knownRegions` 和 `L10n.languages` 里。
3. 运行 `python3 scripts/localize.py`，生成 `.lproj` 和 Swift 代码。每次构建都会自动跑 `--check`。

## 完全卸载

```bash
pkill -x NoBounce; rm -rf "/Applications/No Bounce.app"
defaults delete com.apple.dock no-bouncing 2>/dev/null
defaults delete com.apple.dock launchanim 2>/dev/null
defaults delete sg.jzarkcn.nobounce 2>/dev/null
killall Dock
```

## 改名记录

最早叫 DockFocus，0.4.0 改名为 StillDock。0.5.0 时发现已经有一款同名的商业 Mac 应用 Still Dock，于是改成现在的 No Bounce。中文名“静坞”不变。旧的 `dockfocus://` 和 `stilldock://` 链接照样能用，旧设置会自动搬过来。

## 支持

静坞免费、开源。如果它帮你省下了一点注意力，欢迎[请我喝杯咖啡](https://buymeacoffee.com/jzarkcn.sg)。

## 许可

[MIT](LICENSE)。Mac、macOS 和 Dock 是 Apple Inc. 的商标，静坞与 Apple 没有关联。
