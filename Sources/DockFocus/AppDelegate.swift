import AppKit
import ServiceManagement

/// App 自己的设置（与 Dock 状态分开；Dock 状态始终从系统偏好读取）。
private enum Pref {
    static let showLabel = "showLabel"                 // 菜单栏是否显示“专注/自由”文字
    static let includeLaunchAnim = "includeLaunchAnim" // 专注模式是否同时禁用启动跳动
    static let clickToToggle = "clickToToggle"         // 左键单击直接切换（右键出菜单）
    static let restoreOnQuit = "restoreOnQuit"         // 退出 App 时恢复自由模式

    static func register() {
        UserDefaults.standard.register(defaults: [
            showLabel: true,
            includeLaunchAnim: false,
            clickToToggle: false,
            restoreOnQuit: false,
        ])
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let menu = NSMenu()
    private var refreshTimer: Timer?
    private var isBusy = false
    private var lastRenderedFocus: Bool?

    private var defaults: UserDefaults { .standard }

    // MARK: - 生命周期

    func applicationDidFinishLaunching(_ notification: Notification) {
        Pref.register()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.imagePosition = .imageLeading
        }
        menu.delegate = self
        menu.autoenablesItems = false

        render()

        // 外部（Terminal、其他工具）改了 Dock 偏好时，菜单栏也要跟上。读取成本极低。
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            self?.renderIfChanged()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        if defaults.bool(forKey: Pref.restoreOnQuit), DockController.isBouncingDisabled {
            try? DockController.setFocus(false, includeLaunchAnimation: false)
        }
    }

    // MARK: - 菜单栏渲染

    private func renderIfChanged() {
        guard !isBusy, DockController.isBouncingDisabled != lastRenderedFocus else { return }
        render()
    }

    private func render() {
        guard let button = statusItem.button else { return }
        let focus = DockController.isBouncingDisabled
        lastRenderedFocus = focus

        // 专注：实心月亮（与系统“专注模式”视觉语言一致）；自由：铃铛。
        let symbol = focus ? "moon.fill" : "bell"
        let label = focus ? "专注" : "自由"
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: label)
        image?.isTemplate = true // 自动适配深浅色菜单栏
        button.image = image
        button.title = defaults.bool(forKey: Pref.showLabel) ? " " + label : ""
        button.toolTip = focus
            ? "专注模式：Dock 图标不会跳动提醒"
            : "自由模式：Dock 图标会正常跳动提醒"
        button.appearsDisabled = isBusy
    }

    // MARK: - 点击

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        let isRightClick = event?.type == .rightMouseUp
            || (event?.modifierFlags.contains(.control) ?? false)

        if defaults.bool(forKey: Pref.clickToToggle) && !isRightClick {
            toggle()
        } else {
            showMenu()
        }
    }

    private func showMenu() {
        // 临时挂上菜单再触发点击，这样左右键可以分别处理。
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    // MARK: - NSMenuDelegate

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let focus = DockController.isBouncingDisabled

        let header = NSMenuItem(
            title: focus ? "当前：专注模式（不跳动）" : "当前：自由模式（正常跳动）",
            action: nil, keyEquivalent: "")
        header.isEnabled = false
        header.image = NSImage(systemSymbolName: focus ? "moon.fill" : "bell",
                               accessibilityDescription: nil)
        menu.addItem(header)
        menu.addItem(.separator())

        let toggleItem = NSMenuItem(
            title: focus ? "切换到自由模式" : "切换到专注模式",
            action: #selector(toggle), keyEquivalent: "")
        toggleItem.target = self
        toggleItem.isEnabled = !isBusy
        menu.addItem(toggleItem)

        menu.addItem(.separator())

        menu.addItem(checkItem("专注时也禁用启动跳动", Pref.includeLaunchAnim))
        menu.addItem(checkItem("菜单栏显示文字", Pref.showLabel))
        menu.addItem(checkItem("单击图标直接切换（右键打开菜单）", Pref.clickToToggle))
        menu.addItem(checkItem("退出时恢复自由模式", Pref.restoreOnQuit))

        let login = NSMenuItem(title: "开机自动启动", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())
        let quit = NSMenuItem(title: "退出 DockFocus", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
    }

    private func checkItem(_ title: String, _ key: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: #selector(togglePref(_:)), keyEquivalent: "")
        item.target = self
        item.representedObject = key
        item.state = defaults.bool(forKey: key) ? .on : .off
        return item
    }

    // MARK: - 动作

    @objc private func toggle() {
        guard !isBusy else { return }
        let target = !DockController.isBouncingDisabled
        let includeLaunch = defaults.bool(forKey: Pref.includeLaunchAnim)
        apply(focus: target, includeLaunch: includeLaunch)
    }

    private func apply(focus: Bool, includeLaunch: Bool) {
        isBusy = true
        render()
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = Result { try DockController.setFocus(focus, includeLaunchAnimation: includeLaunch) }
            DispatchQueue.main.async {
                guard let self else { return }
                self.isBusy = false
                self.render()
                if case let .failure(error) = result { self.showError(error) }
            }
        }
    }

    @objc private func togglePref(_ sender: NSMenuItem) {
        guard let key = sender.representedObject as? String else { return }
        defaults.set(!defaults.bool(forKey: key), forKey: key)
        render()

        // 已处于专注模式时修改“启动跳动”选项，立即重新应用。
        if key == Pref.includeLaunchAnim, DockController.isBouncingDisabled {
            apply(focus: true, includeLaunch: defaults.bool(forKey: key))
        }
    }

    @objc private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            showError(error)
        }
    }

    private func showError(_ error: Error) {
        let alert = NSAlert()
        alert.messageText = "DockFocus 操作失败"
        alert.informativeText = error.localizedDescription
        alert.alertStyle = .warning
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
}
