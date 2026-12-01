import AppKit
import ServiceManagement
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private let menu = NSMenu()
    private var refreshTimer: Timer?
    private var isBusy = false
    private var pendingFocus: Bool?            // 忙碌期间收到的最新请求
    private var lastRenderedFocus: Bool?
    private var lastScheduleActive: Bool?
    private var lastIncludeLaunch = false
    private var didLaunch = false
    private var queuedURLCommands: [String] = []

    private var settingsWindow: NSWindow?
    private var welcomeWindow: NSWindow?
    private var tipWindow: NSWindow?

    private var defaults: UserDefaults { .standard }

    // MARK: - 生命周期

    func applicationWillFinishLaunching(_ notification: Notification) {
        Pref.migrateFromLegacy()
        Pref.register()
        // 必须在启动完成前注册，才能接住“被 URL 唤起启动”的那一次。
        NSAppleEventManager.shared().setEventHandler(
            self, andSelector: #selector(handleURLEvent(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass), andEventID: AEEventID(kAEGetURL))
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.imagePosition = .imageLeading
        }
        statusItem = item
        menu.delegate = self
        menu.autoenablesItems = false

        lastIncludeLaunch = defaults.bool(forKey: Pref.includeLaunchAnim)
        render()

        // 启动时若正处于时间段内，进入专注；不在时间段内则不动（尊重当前状态）。
        let active = Schedule.load().isActive(at: Date())
        lastScheduleActive = active
        if active { requestFocus(true) }

        // 外部改了 Dock 偏好时同步菜单栏；顺带检查时间表边界。
        let timer = Timer(timeInterval: 5, repeats: true) { [weak self] _ in
            self?.renderIfChanged()
            self?.checkSchedule()
        }
        RunLoop.main.add(timer, forMode: .common)
        refreshTimer = timer

        NotificationCenter.default.addObserver(
            self, selector: #selector(defaultsChanged),
            name: UserDefaults.didChangeNotification, object: nil)

        didLaunch = true
        queuedURLCommands.forEach(runCommand)
        queuedURLCommands.removeAll()

        if !defaults.bool(forKey: Pref.hasSeenWelcome) {
            showWelcome()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        if defaults.bool(forKey: Pref.restoreOnQuit), DockController.isBouncingDisabled {
            try? DockController.setFocus(false, includeLaunchAnimation: false)
        }
    }

    // 从 Finder / Launchpad 再次打开已在运行的 App 时，打开设置窗口，方便找到入口。
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { showSettings() }
        return true
    }

    // MARK: - URL scheme：nobounce://on | off | toggle | settings

    @objc private func handleURLEvent(_ event: NSAppleEventDescriptor, withReplyEvent reply: NSAppleEventDescriptor) {
        guard let string = event.paramDescriptor(forKeyword: keyDirectObject)?.stringValue,
              let url = URL(string: string),
              ([AppInfo.urlScheme] + AppInfo.legacyURLSchemes).contains(url.scheme?.lowercased() ?? "") else { return }
        let command = (url.host ?? url.path)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/")).lowercased()
        if didLaunch {
            runCommand(command)
        } else {
            queuedURLCommands.append(command)
        }
    }

    private func runCommand(_ command: String) {
        switch command {
        case "on", "focus": requestFocus(true)
        case "off", "normal", "free": requestFocus(false)
        case "toggle": toggle()
        case "settings": showSettings()
        default: NSSound.beep()
        }
    }

    // MARK: - 状态变化

    @objc private func defaultsChanged() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.render()
            let include = self.defaults.bool(forKey: Pref.includeLaunchAnim)
            if include != self.lastIncludeLaunch {
                self.lastIncludeLaunch = include
                // 已处于专注模式时修改“启动跳动”选项，立即重新应用。
                if DockController.isBouncingDisabled { self.requestFocus(true) }
            }
            self.checkSchedule()
        }
    }

    private func checkSchedule() {
        let schedule = Schedule.load()
        let active = schedule.isActive(at: Date())
        guard active != lastScheduleActive else { return }
        lastScheduleActive = active
        guard schedule.enabled else { return } // 关闭时间表本身不改变模式
        requestFocus(active)
    }

    // MARK: - 菜单栏渲染

    private func renderIfChanged() {
        guard !isBusy, DockController.isBouncingDisabled != lastRenderedFocus else { return }
        render()
    }

    private func render() {
        guard let button = statusItem?.button else { return }
        let focus = DockController.isBouncingDisabled
        lastRenderedFocus = focus

        // 专注：实心月亮（与系统“专注模式”视觉语言一致）；默认：铃铛。
        let label = focus ? tr("Focus", "专注") : tr("Normal", "自由")
        let image = NSImage(systemSymbolName: focus ? "moon.fill" : "bell",
                            accessibilityDescription: label)
        image?.isTemplate = true // 自动适配深浅色菜单栏
        button.image = image
        button.title = defaults.bool(forKey: Pref.showLabel) ? " " + label : ""
        button.toolTip = focus
            ? tr("Focus: Dock icons won't bounce", "专注模式：Dock 图标不会跳动提醒")
            : tr("Normal: Dock icons bounce as usual", "自由模式：Dock 图标会正常跳动提醒")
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
        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        statusItem?.menu = nil
    }

    // MARK: - NSMenuDelegate

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let focus = DockController.isBouncingDisabled

        let header = NSMenuItem(
            title: focus ? tr("Focus mode — icons don't bounce", "当前：专注模式（不跳动）")
                         : tr("Normal mode — icons bounce", "当前：自由模式（正常跳动）"),
            action: nil, keyEquivalent: "")
        header.isEnabled = false
        header.image = NSImage(systemSymbolName: focus ? "moon.fill" : "bell",
                               accessibilityDescription: nil)
        menu.addItem(header)

        let schedule = Schedule.load()
        if schedule.enabled {
            let item = NSMenuItem(title: tr("Schedule: ", "时间表：") + schedule.summary,
                                  action: nil, keyEquivalent: "")
            item.isEnabled = false
            item.image = NSImage(systemSymbolName: "clock", accessibilityDescription: nil)
            menu.addItem(item)
        }
        menu.addItem(.separator())

        let toggleItem = NSMenuItem(
            title: focus ? tr("Switch to Normal", "切换到自由模式")
                         : tr("Switch to Focus", "切换到专注模式"),
            action: #selector(toggle), keyEquivalent: "")
        toggleItem.target = self
        toggleItem.isEnabled = !isBusy
        menu.addItem(toggleItem)

        menu.addItem(.separator())

        // 常用开关：与设置窗口“通用”页里的同名选项是同一个设置
        let launchItem = NSMenuItem(
            title: tr("Also Stop Bounce When Apps Open", "也禁止打开 App 时的跳动"),
            action: #selector(toggleLaunchAnimOption), keyEquivalent: "")
        launchItem.target = self
        launchItem.state = defaults.bool(forKey: Pref.includeLaunchAnim) ? .on : .off
        menu.addItem(launchItem)

        let clickItem = NSMenuItem(
            title: tr("Click Icon to Switch (Right-Click for Menu)", "单击图标直接切换（右键打开菜单）"),
            action: #selector(toggleClickOption), keyEquivalent: "")
        clickItem.target = self
        clickItem.state = defaults.bool(forKey: Pref.clickToToggle) ? .on : .off
        menu.addItem(clickItem)

        menu.addItem(.separator())

        let settings = NSMenuItem(title: tr("Settings…", "设置…"),
                                  action: #selector(showSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)

        let welcome = NSMenuItem(title: tr("How It Works", "使用说明"),
                                 action: #selector(showWelcome), keyEquivalent: "")
        welcome.target = self
        menu.addItem(welcome)

        if TipJar.isAvailable {
            let tip = NSMenuItem(title: tr("Buy Me a Coffee ☕", "请我喝杯咖啡 ☕"),
                                 action: #selector(showTip), keyEquivalent: "")
            tip.target = self
            menu.addItem(tip)
        }

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: tr("Quit \(AppInfo.name)", "退出 \(AppInfo.nameZh)"),
                                action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    // MARK: - 动作

    @objc private func toggleLaunchAnimOption() {
        // 改设置即可：defaultsChanged 会在专注模式下立即重新应用
        defaults.set(!defaults.bool(forKey: Pref.includeLaunchAnim), forKey: Pref.includeLaunchAnim)
    }

    @objc private func toggleClickOption() {
        defaults.set(!defaults.bool(forKey: Pref.clickToToggle), forKey: Pref.clickToToggle)
    }

    @objc private func toggle() {
        requestFocus(!DockController.isBouncingDisabled)
    }

    /// 所有切换（菜单、时间表、URL、设置变化）都走这里。忙碌时只记住最新请求。
    private func requestFocus(_ focus: Bool) {
        if isBusy {
            pendingFocus = focus
            return
        }
        let include = defaults.bool(forKey: Pref.includeLaunchAnim)
        let alreadyThere = focus
            ? DockController.isBouncingDisabled && DockController.isLaunchAnimationDisabled == include
            : !DockController.isBouncingDisabled
        if alreadyThere {
            render()
            return
        }

        isBusy = true
        render()
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = Result { try DockController.setFocus(focus, includeLaunchAnimation: include) }
            DispatchQueue.main.async {
                guard let self else { return }
                self.isBusy = false
                self.render()
                if case let .failure(error) = result { self.showError(error) }
                if let next = self.pendingFocus {
                    self.pendingFocus = nil
                    self.requestFocus(next)
                }
            }
        }
    }

    // MARK: - 窗口

    @objc func showSettings() {
        present(&settingsWindow, title: tr("\(AppInfo.name) Settings", "\(AppInfo.nameZh) 设置")) {
            SettingsView()
        }
    }

    @objc func showWelcome() {
        defaults.set(true, forKey: Pref.hasSeenWelcome)
        present(&welcomeWindow, title: tr("Welcome to \(AppInfo.name)", "欢迎使用 \(AppInfo.nameZh)")) {
            WelcomeView(
                openSettings: { [weak self] in
                    self?.welcomeWindow?.close()
                    self?.showSettings()
                },
                close: { [weak self] in self?.welcomeWindow?.close() })
        }
    }

    /// 一次点击：有网页就直接打开；中文用户有收款码就弹出二维码窗口。
    @objc func showTip() {
        if TipJar.prefersQR, let image = TipJar.qrImage {
            let openWeb: (() -> Void)? = TipJar.url.map { url in { NSWorkspace.shared.open(url) } }
            present(&tipWindow, title: tr("Buy Me a Coffee", "请我喝杯咖啡")) {
                TipView(image: image, openWeb: openWeb)
            }
        } else if let url = TipJar.url {
            NSWorkspace.shared.open(url)
        }
    }

    private func present<V: View>(_ window: inout NSWindow?, title: String, @ViewBuilder content: () -> V) {
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: content()))
            w.title = title
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func showError(_ error: Error) {
        let alert = NSAlert()
        alert.messageText = tr("\(AppInfo.name) couldn't switch", "\(AppInfo.nameZh) 操作失败")
        alert.informativeText = error.localizedDescription
        alert.alertStyle = .warning
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
}
