import Foundation

/// App 自己的设置（与 Dock 状态分开；Dock 状态始终从系统偏好读取）。
enum Pref {
    static let showLabel = "showLabel"                 // 菜单栏是否显示模式文字
    static let includeLaunchAnim = "includeLaunchAnim" // 专注模式是否同时禁用启动跳动
    static let clickToToggle = "clickToToggle"         // 左键单击直接切换（右键出菜单）
    static let restoreOnQuit = "restoreOnQuit"         // 退出 App 时恢复默认
    static let hasSeenWelcome = "hasSeenWelcome"       // 是否已看过首次引导

    static let scheduleEnabled = "scheduleEnabled"
    static let scheduleWeekdays = "scheduleWeekdays"   // "2,3,4,5,6"（Calendar.weekday：1=周日…7=周六）
    static let scheduleStart = "scheduleStart"         // 一天中的分钟数，540 = 09:00
    static let scheduleEnd = "scheduleEnd"             // 1080 = 18:00

    /// 从旧名 StillDock / DockFocus 的设置域搬过来（取最新的那个）（只做一次；已在新域里的键不覆盖；欢迎页让新名再出现一次）。
    static func migrateFromLegacy() {
        let d = UserDefaults.standard
        guard !d.bool(forKey: "migratedFromLegacy"),
              let old = AppInfo.legacyBundleIDs.lazy.compactMap({ d.persistentDomain(forName: $0) }).first else { return }
        for (key, value) in old where key != hasSeenWelcome && d.object(forKey: key) == nil {
            d.set(value, forKey: key)
        }
        d.set(true, forKey: "migratedFromLegacy")
    }

    static func register() {
        UserDefaults.standard.register(defaults: [
            showLabel: true,
            includeLaunchAnim: true,   // 0.5.0 起默认开：用户说的“跳”多半是打开 App 时那一下
            clickToToggle: false,
            restoreOnQuit: false,
            hasSeenWelcome: false,
            scheduleEnabled: false,
            scheduleWeekdays: "2,3,4,5,6",
            scheduleStart: 540,
            scheduleEnd: 1080,
        ])
    }
}

/// 按时间表自动切换。只在“进入/离开时间段”的那一刻切换一次，
/// 期间用户手动切换会被尊重，直到下一个边界。
struct Schedule: Equatable {
    var enabled: Bool
    var weekdays: Set<Int>
    var startMinutes: Int
    var endMinutes: Int

    static func load(_ d: UserDefaults = .standard) -> Schedule {
        Schedule(enabled: d.bool(forKey: Pref.scheduleEnabled),
                 weekdays: parseWeekdays(d.string(forKey: Pref.scheduleWeekdays) ?? ""),
                 startMinutes: d.integer(forKey: Pref.scheduleStart),
                 endMinutes: d.integer(forKey: Pref.scheduleEnd))
    }

    static func parseWeekdays(_ s: String) -> Set<Int> {
        Set(s.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            .filter { (1...7).contains($0) })
    }

    static func formatWeekdays(_ set: Set<Int>) -> String {
        set.sorted().map(String.init).joined(separator: ",")
    }

    /// 给定时刻是否处于时间段内。支持跨午夜（如 22:00–07:00，归属开始那天）。
    func isActive(at date: Date, calendar: Calendar = .current) -> Bool {
        guard enabled, !weekdays.isEmpty, startMinutes != endMinutes else { return false }
        let c = calendar.dateComponents([.weekday, .hour, .minute], from: date)
        guard let wd = c.weekday, let h = c.hour, let mi = c.minute else { return false }
        let m = h * 60 + mi
        if startMinutes < endMinutes {
            return weekdays.contains(wd) && m >= startMinutes && m < endMinutes
        }
        if m >= startMinutes { return weekdays.contains(wd) }
        if m < endMinutes { return weekdays.contains(wd == 1 ? 7 : wd - 1) }
        return false
    }

    /// 例如 “工作日 09:00–18:00”。
    var summary: String {
        let days: String
        if weekdays == Set(2...6) {
            days = L10n.scheduleWeekdays
        } else if weekdays.count == 7 {
            days = L10n.scheduleEveryDay
        } else {
            days = Schedule.orderedWeekdays.filter(weekdays.contains)
                .map(Schedule.shortName).joined(separator: L10n.scheduleDaySeparator)
        }
        return "\(days) \(Schedule.clock(startMinutes))–\(Schedule.clock(endMinutes))"
    }

    /// 周一开头的显示顺序。
    static let orderedWeekdays = [2, 3, 4, 5, 6, 7, 1]

    static func shortName(_ weekday: Int) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.locale = L10n.locale
        // 中文、日文用一个字（一 / 月），英文用缩写（Mon）
        let symbols = L10n.current == "en" ? cal.shortStandaloneWeekdaySymbols : cal.veryShortStandaloneWeekdaySymbols
        return symbols[(weekday - 1) % 7]
    }

    static func clock(_ minutes: Int) -> String {
        String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }
}
