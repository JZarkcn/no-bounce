import AppKit
import SwiftUI

let app = NSApplication.shared

// 读任何界面文字之前：先搬旧设置，再把“设置里选的语言”交给系统的本地化机制。
Pref.migrateFromLegacy()
if UserDefaults.standard.string(forKey: L10n.overrideKey) == "zh" {
    UserDefaults.standard.set("zh-Hans", forKey: L10n.overrideKey)
}
L10n.applyLanguageOverride()

#if DEBUG
// 调试用：Debug 版 App 加 --snapshot <目录> [-AppleLanguages "(ja)"]  把各窗口渲染成 PNG，便于检查界面（不改动 Dock）。
if let i = CommandLine.arguments.firstIndex(of: "--snapshot"), i + 1 < CommandLine.arguments.count {
    Pref.register()
    let dir = URL(fileURLWithPath: CommandLine.arguments[i + 1])
    func snap<V: View>(_ name: String, _ view: V) {
        let host = NSHostingView(rootView: view.background(Color(nsColor: .windowBackgroundColor)))
        host.appearance = NSAppearance(named: .aqua)
        host.frame = NSRect(origin: .zero, size: host.fittingSize)
        let window = NSWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        host.display()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return }
        host.cacheDisplay(in: host.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent(name + ".png"))
    }
    snap("welcome", WelcomeView(openSettings: {}, close: {}))
    snap("settings-general", GeneralTab().padding(20).frame(width: 520, height: 480))
    snap("settings-schedule", ScheduleTab().padding(20).frame(width: 520, height: 480))
    snap("settings-focus", FocusLinkTab().padding(20).frame(width: 520, height: 480))
    snap("shortcuts-steps", ShortcutsSetupSteps().padding(24).frame(width: 480))
    exit(0)
}
#endif

let delegate = AppDelegate()
app.delegate = delegate
// 纯菜单栏 App：不显示 Dock 图标、不出现在 ⌘Tab 中（打包后 Info.plist 的 LSUIElement 也会保证这一点）。
app.setActivationPolicy(.accessory)
app.run()
