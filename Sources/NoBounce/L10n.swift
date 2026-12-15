import Foundation

/// URL scheme 和旧名集中放在这里。App 的显示名在 Localization/Strings.csv（CFBundleDisplayName 行）。
enum AppInfo {
    static let urlScheme = "nobounce"
    /// 旧名 StillDock / DockFocus 的 scheme：已有的快捷指令自动化继续可用
    static let legacyURLSchemes = ["stilldock", "dockfocus"]
    /// 旧的设置域，按新到旧排列（0.6.0 起 bundle id 是 sg.jzarkcn.nobounce）
    static let legacyBundleIDs = ["local.nobounce.app", "local.stilldock.app", "local.dockfocus.app"]
}

/// 界面文字都在 Localization/Strings.csv，scripts/localize.py 生成 L10n+Strings.swift 和各语言的 .lproj。
/// 这里只放查表和语言选择。
enum L10n {
    /// 表里有的语言（和 Info.plist 的 CFBundleLocalizations 一致）
    static let languages = ["en", "zh-Hans", "ja"]
    static let overrideKey = "languageOverride"

    /// 启动时选定的界面语言（"" = 跟随系统）。设置窗口据此判断是否需要重启生效。
    static let startupOverride: String = normalized(UserDefaults.standard.string(forKey: overrideKey) ?? "")

    /// 0.5 存的是 "zh"
    static func normalized(_ code: String) -> String { code == "zh" ? "zh-Hans" : code }

    /// 在读任何文字之前调用：把“设置里选的语言”交给系统的本地化机制（AppleLanguages），重启后生效。
    static func applyLanguageOverride(_ code: String = startupOverride) {
        let d = UserDefaults.standard
        if code.isEmpty {
            d.removeObject(forKey: "AppleLanguages")
        } else {
            d.set([code], forKey: "AppleLanguages")
        }
    }

    /// 实际显示的语言：en / zh-Hans / ja
    static var current: String { Bundle.main.preferredLocalizations.first ?? "en" }
    static var isChinese: Bool { current.hasPrefix("zh") }

    static var locale: Locale {
        switch current {
        case let c where c.hasPrefix("zh"): return Locale(identifier: "zh_CN")
        case "ja": return Locale(identifier: "ja_JP")
        default: return Locale(identifier: "en_US")
        }
    }

    static func text(_ key: String, _ english: String) -> String {
        let found = Bundle.main.localizedString(forKey: key, value: "\u{1}", table: "Localizable")
        return found == "\u{1}" ? english : found
    }

    static func fill(_ text: String, _ values: [(String, Any)]) -> String {
        let all: [(String, Any)] = [("app", appName), ("scheme", AppInfo.urlScheme)] + values
        return all.reduce(text) { $0.replacingOccurrences(of: "{" + $1.0 + "}", with: "\($1.1)") }
    }
}
