import Foundation

/// App 名称与 URL scheme 集中放在这里，改名时只需改一处（另需同步 Info.plist）。
enum AppInfo {
    static let name = "No Bounce"            // 文件名、系统提示里显示的名字
    static let nameZh = "静坞"               // 中文界面里的名字
    static let urlScheme = "nobounce"
    /// 旧名 StillDock / DockFocus 的 scheme：已有的快捷指令自动化继续可用
    static let legacyURLSchemes = ["stilldock", "dockfocus"]
    /// 旧名的设置域，按新到旧排列
    static let legacyBundleIDs = ["local.stilldock.app", "local.dockfocus.app"]
}

/// 极简双语：系统首选语言是中文就显示中文，否则显示英文。
/// 可用 `defaults write local.nobounce.app languageOverride zh|en` 强制指定（重启 App 生效）。
enum L10n {
    /// 启动时的语言设置（"" = 跟随系统）。设置窗口据此判断是否需要重启生效。
    static let startupOverride: String = UserDefaults.standard.string(forKey: "languageOverride") ?? ""

    static let isChinese: Bool = {
        if !startupOverride.isEmpty { return startupOverride.hasPrefix("zh") }
        return (Locale.preferredLanguages.first ?? "en").hasPrefix("zh")
    }()

    static var locale: Locale { Locale(identifier: isChinese ? "zh_CN" : "en_US") }
}

/// tr("English", "中文")
func tr(_ en: String, _ zh: String) -> String { L10n.isChinese ? zh : en }
