import AppKit
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralTab()
                .tabItem { Label(L10n.settingsTabGeneral, systemImage: "gearshape") }
            ScheduleTab()
                .tabItem { Label(L10n.settingsTabSchedule, systemImage: "clock") }
            FocusLinkTab()
                .tabItem { Label(L10n.settingsTabFocusLink, systemImage: "moon") }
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
            Toggle(L10n.generalLaunchAnim, isOn: $includeLaunchAnim)
            Toggle(L10n.generalShowLabel, isOn: $showLabel)
            Toggle(L10n.generalClickToToggle, isOn: $clickToToggle)
            Toggle(L10n.generalRestoreOnQuit, isOn: $restoreOnQuit)
            Toggle(L10n.generalOpenAtLogin, isOn: Binding(
                get: { login.enabled },
                set: { login.set($0) }))
            if let error = login.error {
                Text(error).font(.caption).foregroundStyle(.red)
            }

            Section {
                Picker(L10n.generalLanguage, selection: $language) {
                    Text(L10n.generalFollowSystem).tag("")
                    Text(L10n.languageEn).tag("en")
                    Text(L10n.languageZhHans).tag("zh-Hans")
                    Text(L10n.languageJa).tag("ja")
                }
                if language != L10n.startupOverride {
                    HStack {
                        Text(L10n.generalRestartToApply)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button(L10n.generalRestartNow) { relaunch() }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    @AppStorage(L10n.overrideKey) private var language = L10n.startupOverride

    private func relaunch() {
        L10n.applyLanguageOverride(language)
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
            Toggle(L10n.scheduleEnable,
                   isOn: $enabled)

            Group {
                LabeledContent(L10n.scheduleDays) {
                    HStack(spacing: 4) {
                        ForEach(Schedule.orderedWeekdays, id: \.self) { day in
                            Toggle(Schedule.shortName(day), isOn: dayBinding(day))
                                .toggleStyle(.button)
                        }
                    }
                }
                DatePicker(L10n.scheduleStart, selection: timeBinding($start),
                           displayedComponents: .hourAndMinute)
                DatePicker(L10n.scheduleEnd, selection: timeBinding($end),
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
            return L10n.scheduleSameTime
        }
        var text = L10n.scheduleExplain
        if enabled {
            text += "\n" + (s.isActive(at: Date())
                ? L10n.scheduleNowInside
                : L10n.scheduleNowOutside)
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
                Text(L10n.focusLinkIntro)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section(L10n.focusLinkSetupOnce) {
                ShortcutsSetupSteps().padding(.vertical, 4)
            }
            Section {
                Text(L10n.focusLinkTerminal)
                    .font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
            }
        }
        .formStyle(.grouped)
    }
}
