import SwiftUI

/// 首次启动弹窗（菜单“使用说明”可再次打开）。
/// 上部：开始使用（必看，几秒钟）。下部：跟专注模式联动（可选，默认折叠）。
struct WelcomeView: View {
    let openSettings: () -> Void
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            top.padding(24)
            divider
            bottom.padding(.horizontal, 24).padding(.vertical, 16)
        }
        .frame(width: 480)
    }

    // MARK: 上部：开始使用

    private var top: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: "moon.fill").font(.system(size: 28)).foregroundStyle(.indigo)
                VStack(alignment: .leading, spacing: 2) {
                    Text(tr("\(AppInfo.name) is ready", "\(AppInfo.nameZh) 已就绪")).font(.title2.bold())
                    Text(tr("Stop Dock icons from bouncing while you focus.",
                            "专注时，让 Dock 图标不再跳动打扰你。"))
                        .foregroundStyle(.secondary)
                }
            }

            MenuBarMock()

            VStack(alignment: .leading, spacing: 8) {
                bullet("hand.tap", tr("Click the icon in the menu bar to switch.", "点菜单栏里的图标就能切换。"))
                bullet("arrow.triangle.2.circlepath",
                       tr("The Dock blinks for a second when you switch. That's normal.",
                          "切换时 Dock 会闪一下，这是正常的。"))
                bullet("bell.badge", tr("Badges and notifications still arrive; only the bounce stops.",
                                        "红色角标和通知照常，只是图标不再跳。"))
            }

            HStack {
                Button(tr("Settings…", "设置…"), action: openSettings)
                Spacer()
                Button(tr("Start Using", "开始使用"), action: close)
                    .keyboardShortcut(.defaultAction)
                    .controlSize(.large)
            }
        }
    }

    private func bullet(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol).foregroundStyle(.indigo).frame(width: 18)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: 分界

    private var divider: some View {
        HStack(spacing: 10) {
            Rectangle().fill(Color.secondary.opacity(0.3)).frame(height: 1)
            Text(tr("Optional", "可选")).font(.caption.weight(.medium)).foregroundStyle(.secondary)
            Rectangle().fill(Color.secondary.opacity(0.3)).frame(height: 1)
        }
        .padding(.horizontal, 24)
    }

    // MARK: 下部：专注模式联动（默认折叠）

    private var bottom: some View {
        DisclosureGroup {
            ShortcutsSetupSteps().padding(.top, 12)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(tr("Switch automatically with Do Not Disturb", "开勿扰时自动切换"))
                    .font(.headline)
                Text(tr("Set up once in Shortcuts, about a minute. Skip it if you like.",
                        "在“快捷指令”里设置一次，约 1 分钟。不需要可以跳过。"))
                    .font(.callout).foregroundStyle(.secondary)
            }
        }
    }
}

/// 菜单栏示意：右上角的图标长什么样、点哪里。
private struct MenuBarMock: View {
    var body: some View {
        HStack(spacing: 14) {
            Spacer()
            Image(systemName: "wifi").foregroundStyle(.secondary)
            Image(systemName: "battery.75percent").foregroundStyle(.secondary)
            HStack(spacing: 4) {
                Image(systemName: "bell")
                Text(tr("Normal", "自由"))
            }
            .font(.system(size: 13, weight: .medium))
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color.indigo.opacity(0.15)))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.indigo, lineWidth: 2).padding(-3))
            Text("9:41").foregroundStyle(.secondary)
        }
        .font(.system(size: 13))
        .padding(.horizontal, 14).padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.05)))
        .overlay(alignment: .bottomTrailing) {
            Text(tr("Top right of your screen", "在屏幕右上角"))
                .font(.caption2).foregroundStyle(.secondary)
                .offset(y: 16).padding(.trailing, 60)
        }
        .padding(.bottom, 12)
    }
}
