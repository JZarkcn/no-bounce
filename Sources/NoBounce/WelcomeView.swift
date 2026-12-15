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
                    Text(L10n.welcomeReady).font(.title2.bold())
                    Text(L10n.welcomeSubtitle)
                        .foregroundStyle(.secondary)
                }
            }

            MenuBarMock()

            VStack(alignment: .leading, spacing: 8) {
                bullet("hand.tap", L10n.welcomeClick)
                bullet("arrow.triangle.2.circlepath",
                       L10n.welcomeDockBlinks)
                bullet("bell.badge", L10n.welcomeBadges)
            }

            HStack {
                Button(L10n.menuSettings, action: openSettings)
                Spacer()
                Button(L10n.welcomeStart, action: close)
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
            Text(L10n.welcomeOptional).font(.caption.weight(.medium)).foregroundStyle(.secondary)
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
                Text(L10n.welcomeDndTitle)
                    .font(.headline)
                Text(L10n.welcomeDndSubtitle)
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
                Text(L10n.modeNormal)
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
            Text(L10n.welcomeMenuBarHint)
                .font(.caption2).foregroundStyle(.secondary)
                .offset(y: 16).padding(.trailing, 60)
        }
        .padding(.bottom, 12)
    }
}
