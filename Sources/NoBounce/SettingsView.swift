import AppKit
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralTab()
                .tabItem { Label(tr("General", "通用"), systemImage: "gearshape") }
            ScheduleTab()
                .tabItem { Label(tr("Schedule", "时间表"), systemImage: "clock") }
            FocusLinkTab()
                .tabItem { Label(tr("Focus Link", "专注联动"), systemImage: "moon") }
        }
        .padding(20)
        .frame(width: 520, height: 480)
    }
}

// MARK: - 通用

struct GeneralTab: View {
    @AppStorage(Pref.includeLaunchAnim) private var includeLaunchAnim = true
    @AppStorage(Pref.showLabel) private var showLabel = true
    @AppStorage(Pref.clickToToggle) private var clickToToggle = false
    @AppStorage(Pref.restoreOnQuit) private var restoreOnQuit = false
    // 只有命令行工具（无 Xcode）时 SwiftUI 的 @State 宏插件不可用，改用 ObservableObject。
    @StateObject private var login = LoginItemModel()

    var body: some View {
        Form {
            Toggle(tr("In Focus, also stop the bounce when apps open",
                      "专注时也禁用 App 打开时的跳动"), isOn: $includeLaunchAnim)
            Toggle(tr("Show mode name in the menu bar", "菜单栏显示模式文字"), isOn: $showLabel)
            Toggle(tr("Click the icon to switch (right-click for menu)",
                      "单击图标直接切换（右键打开菜单）"), isOn: $clickToToggle)
            Toggle(tr("Return to Normal when quitting", "退出时恢复自由模式"), isOn: $restoreOnQuit)
            Toggle(tr("Open at login", "开机自动启动"), isOn: Binding(
                get: { login.enabled },
                set: { login.set($0) }))
            if let error = login.error {
                Text(error).font(.caption).foregroundStyle(.red)
            }

            Section {
                Picker(tr("Language", "语言"), selection: $language) {
                    Text(tr("Follow system", "跟随系统")).tag("")
                    Text("English").tag("en")
                    Text("简体中文").tag("zh")
                }
                if language != L10n.startupOverride {
                    HStack {
                        Text(tr("Restart \(AppInfo.name) to apply.", "重新打开 \(AppInfo.nameZh) 后生效。"))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button(tr("Restart Now", "立即重新打开")) { relaunch() }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    @AppStorage("languageOverride") private var language = ""

    private func relaunch() {
        let path = Bundle.main.bundlePath
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = ["-c", "sleep 1; /usr/bin/open \"$0\"", path]
        try? task.run()
        NSApp.terminate(nil)
    }
}

private final class LoginItemModel: ObservableObject {
    @Published var enabled = SMAppService.mainApp.status == .enabled
    @Published var error: String?

    func set(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
        enabled = SMAppService.mainApp.status == .enabled
    }
}

// MARK: - 时间表

struct ScheduleTab: View {
    @AppStorage(Pref.scheduleEnabled) private var enabled = false
    @AppStorage(Pref.scheduleWeekdays) private var weekdaysString = "2,3,4,5,6"
    @AppStorage(Pref.scheduleStart) private var start = 540
    @AppStorage(Pref.scheduleEnd) private var end = 1080

    var body: some View {
        Form {
            Toggle(tr("Switch to Focus automatically on a schedule", "按时间表自动切换到专注模式"),
                   isOn: $enabled)

            Group {
                LabeledContent(tr("Days", "日期")) {
                    HStack(spacing: 4) {
                        ForEach(Schedule.orderedWeekdays, id: \.self) { day in
                            Toggle(Schedule.shortName(day), isOn: dayBinding(day))
                                .toggleStyle(.button)
                        }
                    }
                }
                DatePicker(tr("Start", "开始"), selection: timeBinding($start),
                           displayedComponents: .hourAndMinute)
                DatePicker(tr("End", "结束"), selection: timeBinding($end),
                           displayedComponents: .hourAndMinute)
            }
            .disabled(!enabled)

            Section {
                Text(footnote).font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
        .environment(\.locale, L10n.locale)
    }

    private var footnote: String {
        let s = Schedule.load()
        if start == end {
            return tr("Start and end are the same time, so the schedule never runs.",
                      "开始和结束时间相同，时间表不会生效。")
        }
        var text = tr(
            "Focus turns on at the start time and back to Normal at the end time. You can still switch by hand in between; the schedule only acts at those two moments.",
            "到开始时间自动进入专注，到结束时间自动恢复自由。中间仍可手动切换，时间表只在这两个时刻动作。")
        if enabled {
            text += "\n" + (s.isActive(at: Date())
                ? tr("Right now: inside the schedule.", "现在：在时间段内。")
                : tr("Right now: outside the schedule.", "现在：不在时间段内。"))
        }
        return text
    }

    private func dayBinding(_ day: Int) -> Binding<Bool> {
        Binding(
            get: { Schedule.parseWeekdays(weekdaysString).contains(day) },
            set: { on in
                var set = Schedule.parseWeekdays(weekdaysString)
                if on { set.insert(day) } else { set.remove(day) }
                weekdaysString = Schedule.formatWeekdays(set)
            })
    }

    private func timeBinding(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(bySettingHour: minutes.wrappedValue / 60,
                                      minute: minutes.wrappedValue % 60,
                                      second: 0, of: Date()) ?? Date()
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                minutes.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            })
    }
}

// MARK: - 专注联动（通过“快捷指令”自动化 + URL scheme）

struct FocusLinkTab: View {
    var body: some View {
        Form {
            Section {
                Text(tr(
                    "Follow a macOS Focus: when Do Not Disturb (or any Focus) turns on, \(AppInfo.name) switches to Focus; when it turns off, back to Normal.",
                    "跟随系统的专注模式：勿扰（或任何专注模式）打开时，\(AppInfo.nameZh) 自动进入专注；关闭时自动恢复自由。"))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section(tr("Set up once, about a minute", "一次性设置，约 1 分钟")) {
                ShortcutsSetupSteps().padding(.vertical, 4)
            }
            Section {
                Text(tr("Also works from Terminal or launchers: open \(AppInfo.urlScheme)://toggle",
                        "终端或启动器里也可用：open \(AppInfo.urlScheme)://toggle"))
                    .font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
            }
        }
        .formStyle(.grouped)
    }
}
