# Launch post drafts

Fill in the links before posting: `https://github.com/JZarkcn/no-bounce` is the GitHub repo URL, `<release>` is the release page.

Post one at a time, a day or two apart, so you can answer comments on each one. Suggested order: V2EX, then r/macapps, then Show HN, then 少数派.

---

## Show HN (Hacker News)

**Title**

Show HN: No Bounce – a menu bar switch to stop Dock icons bouncing on macOS

**Text**

I kept losing my train of thought to bouncing Dock icons, so I made a tiny menu bar app that turns the bouncing off while I work and back on afterwards.

To be upfront: under the hood it's the same `defaults write com.apple.dock no-bouncing -bool true` + `killall Dock` trick that has been around since at least 2009. What the app adds is the part I kept forgetting to do by hand:

- one click in the menu bar, with the current mode always visible
- a schedule (e.g. weekdays 9–18, overnight ranges work)
- following Do Not Disturb through a Shortcuts automation (macOS 26+), with a guide in the app
- URL commands (`nobounce://on|off|toggle`) for Raycast/Alfred/scripts
- switching back deletes the key instead of writing false, so the Mac returns to its real default

The trade-off is that the Dock restarts on every switch, so it blinks for about a second. Badges and notifications still arrive; only the bounce stops.

It's about 1,000 lines of Swift, MIT licensed, no network access, no dependencies. It isn't notarized yet (I wanted to see if anyone else wants this before paying for a Developer ID), so the first launch needs "Open Anyway" in Privacy & Security, or you can build from source.

https://github.com/JZarkcn/no-bounce

I'd love to hear whether a schedule or the Focus link is more useful to you, and whether anyone has found a way to stop bouncing without restarting the Dock.

---

## r/macapps

**Title**

[Free/Open source] No Bounce – stop Dock icons bouncing while you focus, one click from the menu bar

**Text**

Hi r/macapps! I made a small free app for something that bugged me: Dock icons bouncing for attention in the middle of focused work.

**What it does**

- 🌙 Focus / 🔔 Normal switch in the menu bar
- Schedule: switch on chosen days and hours
- Follows Do Not Disturb via a Shortcuts automation (macOS 26+), with step-by-step setup in the app
- URL commands for Raycast, Alfred and Shortcuts
- No Dock icon, no network access, no tracking. English and Chinese.

**How it works:** it toggles the Dock's hidden `no-bouncing` setting and restarts the Dock, so the Dock blinks for a second when you switch. Badges and notifications still show up.

**Heads-up:** it isn't notarized yet, so the first time you open it you'll need System Settings → Privacy & Security → Open Anyway. The source is on GitHub if you'd rather build it yourself.

Download and source: https://github.com/JZarkcn/no-bounce

Feedback welcome, especially on what would make this worth keeping in your menu bar. It's free; if it helps, there's a tip jar: https://buymeacoffee.com/jzarkcn.sg

---

## V2EX（分享创造）

**标题**

做了个小工具「静坞 No Bounce」：专注时一键让 Dock 图标别再跳

**正文**

工作时最烦的就是 Dock 里某个图标突然开始跳，注意力一下就被拉走了。于是写了个菜单栏小工具，专注时关掉跳动，忙完再打开。

功能：

- 菜单栏显示当前模式，🌙 专注 / 🔔 自由，点一下切换
- 时间表：比如工作日 9:00–18:00 自动切换，支持跨午夜
- 跟着“勿扰模式”切换（macOS 26+）：在快捷指令里设一次自动化，App 里有图文步骤
- URL 命令 `nobounce://on|off|toggle`，Raycast、Alfred、脚本都能调用
- 没有 Dock 图标、不联网、不收集数据，中英双语

原理很简单，就是大家熟悉的 `defaults write com.apple.dock no-bouncing -bool true` 加 `killall Dock`，所以切换时 Dock 会闪一下。App 做的是把这件事变成一键、可定时、能跟勿扰联动。切回自由模式时会删除这个设置，而不是写成 false，让系统回到真正的默认状态。

还没有付费的 Apple 开发者签名，第一次打开要去“隐私与安全性”点一下“仍要打开”。DMG 里带了图文安装指南，也可以自己从源码编译。

MIT 开源，约 1000 行 Swift：https://github.com/JZarkcn/no-bounce

免费使用。觉得有用的话，可以请我喝杯咖啡：https://buymeacoffee.com/jzarkcn.sg

欢迎提意见，也想知道大家觉得时间表和勿扰联动哪个更有用。

---

## 少数派（Matrix 社区投稿）

**标题**

用一个菜单栏开关，让 Mac 的 Dock 图标在专注时安静下来

**正文提纲**（少数派投稿要求原创长文，下面是结构和要点，按自己的话展开）

1. **场景：** 写东西或开会时，Dock 图标一跳，注意力就断了。macOS 的勿扰模式能挡住通知，但挡不住 Dock 跳动。
2. **系统本来就能关：** 介绍 `no-bouncing` 这个隐藏设置，它至少从 2009 年就有了。给出终端命令，说明为什么要重启 Dock。
3. **为什么还要做个 App：** 手动敲命令记不住、切不回来，也没法跟专注模式联动。
4. **静坞怎么用：** 配图走一遍：欢迎窗口 → 菜单栏切换 → 时间表 → 用快捷指令跟勿扰联动。
5. **局限，坦白说：** 切换时 Dock 闪一下；角标和通知照常；没有开发者签名，第一次要手动放行。
6. **下载和源码：** https://github.com/JZarkcn/no-bounce，MIT 开源，不联网。打赏链接：https://buymeacoffee.com/jzarkcn.sg

截图可以用 `docs/screenshots/zh/` 里的图。
