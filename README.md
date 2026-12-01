# DockFocus

macOS 菜单栏小工具：一键禁止 Dock 图标跳动提醒，保护专注。

- 菜单栏右上角常驻图标，**直观显示当前模式**：
  - 🌙 `专注` —— Dock 图标不会跳动
  - 🔔 `自由` —— 系统默认行为，图标正常跳动
- 点击图标打开菜单切换；也可设置成“单击直接切换、右键开菜单”。
- 无 Dock 图标、不进 ⌘Tab（`LSUIElement`）。

## 调研结论

| 项 | 内容 | 性质 |
|---|---|---|
| 跳动来源 | App 调用 `NSApplication.requestUserAttention(_:)`，由 Dock 进程渲染跳动 | 已知事实 |
| 关闭“求关注”跳动 | `defaults write com.apple.dock no-bouncing -bool true` + `killall Dock` | 未公开键，社区长期使用；有 Tahoe 时代的教程仍推荐此法，但未找到 Apple 官方文档 |
| 关闭“启动”跳动 | `defaults write com.apple.dock launchanim -bool false` + `killall Dock` | 系统设置里“为打开的应用程序显示动画”的同一开关 |
| 生效方式 | 必须重启 Dock；Dock 由 launchd 托管，被 kill 后立即自启 | 已知事实 |
| 其他方案 | 给每个 App 注入代码拦截 `requestUserAttention`：需要关闭 SIP、侵入性强、易随系统更新失效 | 已否决 |

### 设计取舍

- **状态唯一真相源 = 系统偏好 `com.apple.dock`**。App 不另存“当前模式”，每次渲染都重新读取；在 Terminal 手动改过也会在 5 秒内同步到菜单栏。
- **恢复自由模式时删除键**，而不是写入 `false`，让偏好回到系统默认、可完全回滚。
- **写入后先校验再重启 Dock**；校验失败会弹窗而不是让 UI 与实际状态不一致。
- **代价**：每次切换 Dock 会闪一下（约 1 秒），打开中的 Launchpad / 调度中心会被关闭。窗口、桌面空间不受影响。
- **局限**：跳动被关闭后，提醒本身仍在——红色角标、通知中心照常。只是不再用动画抢注意力。

## 构建与安装

需要 macOS 13+、Xcode Command Line Tools（`xcode-select --install`）。

```bash
git clone <本仓库地址> && cd DockFocus
scripts/build-app.sh            # 产物：build/DockFocus.app、build/DockFocus.zip(+ .sha256)
scripts/build-app.sh --install  # 同时复制到 /Applications 并启动
```

开发调试：`swift run`（未打包时“开机自动启动”不可用，其余功能正常）。

ad-hoc 签名的 App 首次打开如被 Gatekeeper 拦截：右键 → 打开，或
`xattr -dr com.apple.quarantine /Applications/DockFocus.app`。

## 菜单项

| 菜单项 | 说明 | 默认 |
|---|---|---|
| 切换到专注/自由模式 | 写偏好 + 重启 Dock | — |
| 专注时也禁用启动跳动 | 同时设置 `launchanim=false` | 关 |
| 菜单栏显示文字 | 关闭后只显示图标 | 开 |
| 单击图标直接切换 | 左键切换，右键 / ⌃点击开菜单 | 关 |
| 退出时恢复自由模式 | 退出 App 时回到系统默认 | 关 |
| 开机自动启动 | `SMAppService.mainApp` | 关 |

## 不装 App 的等价命令

```bash
scripts/dockfocus.sh on      # 专注
scripts/dockfocus.sh off     # 自由
scripts/dockfocus.sh status
```

## 完全卸载

```bash
pkill -x DockFocus; rm -rf /Applications/DockFocus.app
defaults delete com.apple.dock no-bouncing 2>/dev/null
defaults delete com.apple.dock launchanim 2>/dev/null
defaults delete local.dockfocus.app 2>/dev/null
killall Dock
```

## 项目结构

```
Package.swift
Sources/DockFocus/
  main.swift            入口，accessory 模式
  AppDelegate.swift     菜单栏图标、菜单、设置
  DockController.swift  读写 com.apple.dock 偏好、校验、重启 Dock
Resources/Info.plist    LSUIElement 等
scripts/build-app.sh    构建 .app + ad-hoc 签名 + zip/sha256
scripts/dockfocus.sh    命令行版本
```
