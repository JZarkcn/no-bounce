import AppKit

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
// 纯菜单栏 App：不显示 Dock 图标、不出现在 ⌘Tab 中（打包后 Info.plist 的 LSUIElement 也会保证这一点）。
app.setActivationPolicy(.accessory)
app.run()
