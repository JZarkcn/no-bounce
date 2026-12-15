// Generated from Localization/Strings.csv by scripts/localize.py. Do not edit.
// Add or change sentences in the table, then run the script.
import Foundation

extension L10n {
    /// The app's name in the user's language (CFBundleDisplayName row).
    static var appName: String {
        let found = Bundle.main.localizedString(forKey: "CFBundleDisplayName", value: "\u{1}", table: "InfoPlist")
        return found == "\u{1}" ? "No Bounce" : found
    }

    /// 专注
    static var modeFocus: String { fill(text("mode.focus", "Focus"), []) }
    /// 自由
    static var modeNormal: String { fill(text("mode.normal", "Normal"), []) }
    /// 专注模式：Dock 图标不会跳动提醒
    static var statusTipFocus: String { fill(text("status.tipFocus", "Focus: Dock icons won't bounce"), []) }
    /// 自由模式：Dock 图标会正常跳动提醒
    static var statusTipNormal: String { fill(text("status.tipNormal", "Normal: Dock icons bounce as usual"), []) }
    /// 当前：专注模式（不跳动）
    static var menuHeaderFocus: String { fill(text("menu.headerFocus", "Focus mode — icons don't bounce"), []) }
    /// 当前：自由模式（正常跳动）
    static var menuHeaderNormal: String { fill(text("menu.headerNormal", "Normal mode — icons bounce"), []) }
    /// 时间表：{summary}
    static func menuSchedule(summary: Any) -> String { fill(text("menu.schedule", "Schedule: {summary}"), [("summary", summary)]) }
    /// 切换到自由模式
    static var menuSwitchToNormal: String { fill(text("menu.switchToNormal", "Switch to Normal"), []) }
    /// 切换到专注模式
    static var menuSwitchToFocus: String { fill(text("menu.switchToFocus", "Switch to Focus"), []) }
    /// 也禁止打开 App 时的跳动
    static var menuLaunchOption: String { fill(text("menu.launchOption", "Also Stop Bounce When Apps Open"), []) }
    /// 单击图标直接切换（右键打开菜单）
    static var menuClickOption: String { fill(text("menu.clickOption", "Click Icon to Switch (Right-Click for Menu)"), []) }
    /// 设置…
    static var menuSettings: String { fill(text("menu.settings", "Settings…"), []) }
    /// 使用说明
    static var menuHowItWorks: String { fill(text("menu.howItWorks", "How It Works"), []) }
    /// 请我喝杯咖啡 ☕
    static var menuTip: String { fill(text("menu.tip", "Buy Me a Coffee ☕"), []) }
    /// 退出 {app}
    static var menuQuit: String { fill(text("menu.quit", "Quit {app}"), []) }
    /// {app} 设置
    static var windowSettings: String { fill(text("window.settings", "{app} Settings"), []) }
    /// 欢迎使用 {app}
    static var windowWelcome: String { fill(text("window.welcome", "Welcome to {app}"), []) }
    /// 请我喝杯咖啡
    static var windowTip: String { fill(text("window.tip", "Buy Me a Coffee"), []) }
    /// {app} 操作失败
    static var errorTitle: String { fill(text("error.title", "{app} couldn't switch"), []) }
    /// 命令失败（{code}）：{command}
    static func errorCommand(code: Any, command: Any) -> String { fill(text("error.command", "Command failed ({code}): {command}"), [("code", code), ("command", command)]) }
    /// 写入后校验失败：{key}
    static func errorVerify(key: Any) -> String { fill(text("error.verify", "Setting did not stick after writing: {key}"), [("key", key)]) }
    /// 工作日
    static var scheduleWeekdays: String { fill(text("schedule.weekdays", "Weekdays"), []) }
    /// 每天
    static var scheduleEveryDay: String { fill(text("schedule.everyDay", "Every day"), []) }
    /// 、
    static var scheduleDaySeparator: String { fill(text("schedule.daySeparator", ", "), []) }
    /// 通用
    static var settingsTabGeneral: String { fill(text("settings.tabGeneral", "General"), []) }
    /// 时间表
    static var settingsTabSchedule: String { fill(text("settings.tabSchedule", "Schedule"), []) }
    /// 专注联动
    static var settingsTabFocusLink: String { fill(text("settings.tabFocusLink", "Focus Link"), []) }
    /// 专注时也禁用 App 打开时的跳动
    static var generalLaunchAnim: String { fill(text("general.launchAnim", "In Focus, also stop the bounce when apps open"), []) }
    /// 菜单栏显示模式文字
    static var generalShowLabel: String { fill(text("general.showLabel", "Show mode name in the menu bar"), []) }
    /// 单击图标直接切换（右键打开菜单）
    static var generalClickToToggle: String { fill(text("general.clickToToggle", "Click the icon to switch (right-click for menu)"), []) }
    /// 退出时恢复自由模式
    static var generalRestoreOnQuit: String { fill(text("general.restoreOnQuit", "Return to Normal when quitting"), []) }
    /// 开机自动启动
    static var generalOpenAtLogin: String { fill(text("general.openAtLogin", "Open at login"), []) }
    /// 语言
    static var generalLanguage: String { fill(text("general.language", "Language"), []) }
    /// 跟随系统
    static var generalFollowSystem: String { fill(text("general.followSystem", "Follow system"), []) }
    /// 重新打开 {app} 后生效。
    static var generalRestartToApply: String { fill(text("general.restartToApply", "Restart {app} to apply."), []) }
    /// 立即重新打开
    static var generalRestartNow: String { fill(text("general.restartNow", "Restart Now"), []) }
    /// English
    static var languageEn: String { fill(text("language.en", "English"), []) }
    /// 简体中文
    static var languageZhHans: String { fill(text("language.zhHans", "简体中文"), []) }
    /// 日本語
    static var languageJa: String { fill(text("language.ja", "日本語"), []) }
    /// 按时间表自动切换到专注模式
    static var scheduleEnable: String { fill(text("schedule.enable", "Switch to Focus automatically on a schedule"), []) }
    /// 日期
    static var scheduleDays: String { fill(text("schedule.days", "Days"), []) }
    /// 开始
    static var scheduleStart: String { fill(text("schedule.start", "Start"), []) }
    /// 结束
    static var scheduleEnd: String { fill(text("schedule.end", "End"), []) }
    /// 开始和结束时间相同，时间表不会生效。
    static var scheduleSameTime: String { fill(text("schedule.sameTime", "Start and end are the same time, so the schedule never runs."), []) }
    /// 到开始时间自动进入专注，到结束时间自动恢复自由。中间仍可手动切换，时间表只在这两个时刻动作。
    static var scheduleExplain: String { fill(text("schedule.explain", "Focus turns on at the start time and back to Normal at the end time. You can still switch by hand in between; the schedule only acts at those two moments."), []) }
    /// 现在：在时间段内。
    static var scheduleNowInside: String { fill(text("schedule.nowInside", "Right now: inside the schedule."), []) }
    /// 现在：不在时间段内。
    static var scheduleNowOutside: String { fill(text("schedule.nowOutside", "Right now: outside the schedule."), []) }
    /// 跟随系统的专注模式：勿扰（或任何专注模式）打开时，{app} 自动进入专注；关闭时自动恢复自由。
    static var focusLinkIntro: String { fill(text("focusLink.intro", "Follow a macOS Focus: when Do Not Disturb (or any Focus) turns on, {app} switches to Focus; when it turns off, back to Normal."), []) }
    /// 一次性设置，约 1 分钟
    static var focusLinkSetupOnce: String { fill(text("focusLink.setupOnce", "Set up once, about a minute"), []) }
    /// 终端或启动器里也可用：open {scheme}://toggle
    static var focusLinkTerminal: String { fill(text("focusLink.terminal", "Also works from Terminal or launchers: open {scheme}://toggle"), []) }
    /// {app} 已就绪
    static var welcomeReady: String { fill(text("welcome.ready", "{app} is ready"), []) }
    /// 专注时，让 Dock 图标不再跳动打扰你。
    static var welcomeSubtitle: String { fill(text("welcome.subtitle", "Stop Dock icons from bouncing while you focus."), []) }
    /// 点菜单栏里的图标就能切换。
    static var welcomeClick: String { fill(text("welcome.click", "Click the icon in the menu bar to switch."), []) }
    /// 切换时 Dock 会闪一下，这是正常的。
    static var welcomeDockBlinks: String { fill(text("welcome.dockBlinks", "The Dock blinks for a second when you switch. That's normal."), []) }
    /// 红色角标和通知照常，只是图标不再跳。
    static var welcomeBadges: String { fill(text("welcome.badges", "Badges and notifications still arrive; only the bounce stops."), []) }
    /// 开始使用
    static var welcomeStart: String { fill(text("welcome.start", "Start Using"), []) }
    /// 可选
    static var welcomeOptional: String { fill(text("welcome.optional", "Optional"), []) }
    /// 开勿扰时自动切换
    static var welcomeDndTitle: String { fill(text("welcome.dndTitle", "Switch automatically with Do Not Disturb"), []) }
    /// 在“快捷指令”里设置一次，约 1 分钟。不需要可以跳过。
    static var welcomeDndSubtitle: String { fill(text("welcome.dndSubtitle", "Set up once in Shortcuts, about a minute. Skip it if you like."), []) }
    /// 在屏幕右上角
    static var welcomeMenuBarHint: String { fill(text("welcome.menuBarHint", "Top right of your screen"), []) }
    /// 打开“快捷指令”，新建自动化
    static var stepsOpenTitle: String { fill(text("steps.openTitle", "Open Shortcuts and add an Automation"), []) }
    /// 打开“快捷指令”
    static var stepsOpenButton: String { fill(text("steps.openButton", "Open Shortcuts"), []) }
    /// 选专注模式和触发时机
    static var stepsPickTitle: String { fill(text("steps.pickTitle", "Pick the Focus and when it runs"), []) }
    /// 添加“打开 URL”，填这个链接
    static var stepsAddURL: String { fill(text("steps.addURL", "Add “Open URLs” with this link"), []) }
    /// 再建一个“关闭时”，填
    static var stepsRepeatOff: String { fill(text("steps.repeatOff", "Repeat for “When Turning Off” with"), []) }
    /// 需要 macOS 26 或更新。任何专注模式都可以，不限于勿扰。
    static var stepsRequirement: String { fill(text("steps.requirement", "Needs macOS 26 or later. Works with any Focus, not just Do Not Disturb."), []) }
    /// 复制
    static var stepsCopy: String { fill(text("steps.copy", "Copy"), []) }
    /// 已复制
    static var stepsCopied: String { fill(text("steps.copied", "Copied"), []) }
    /// 快捷指令
    static var crumbShortcuts: String { fill(text("crumb.shortcuts", "Shortcuts"), []) }
    /// 自动化
    static var crumbAutomation: String { fill(text("crumb.automation", "Automation"), []) }
    /// 专注模式
    static var crumbFocus: String { fill(text("crumb.focus", "Focus"), []) }
    /// 勿扰模式
    static var crumbDnd: String { fill(text("crumb.dnd", "Do Not Disturb"), []) }
    /// 打开时
    static var crumbTurningOn: String { fill(text("crumb.turningOn", "When Turning On"), []) }
    /// 立即运行
    static var crumbRunImmediately: String { fill(text("crumb.runImmediately", "Run Immediately"), []) }
    /// 谢谢你的咖啡 ☕
    static var tipThanks: String { fill(text("tip.thanks", "Thanks for the coffee ☕"), []) }
    /// 用手机微信或支付宝扫一扫，金额随意。
    static var tipScan: String { fill(text("tip.scan", "Scan with your phone. Any amount helps."), []) }
    /// 用银行卡 / Apple Pay 支付
    static var tipCard: String { fill(text("tip.card", "Pay by card instead"), []) }
}
