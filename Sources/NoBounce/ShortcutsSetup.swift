import AppKit
import SwiftUI

/// “跟专注模式联动”的分步说明：每一步用“面包屑”标出要点的地方，欢迎窗口和设置页共用。
struct ShortcutsSetupSteps: View {
    @StateObject private var copied = CopyFeedback()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            StepRow(n: 1, title: L10n.stepsOpenTitle) {
                Crumbs([L10n.crumbShortcuts, L10n.crumbAutomation, "+"])
                Button(L10n.stepsOpenButton, action: openShortcuts)
                    .controlSize(.small)
            }
            StepRow(n: 2, title: L10n.stepsPickTitle) {
                Crumbs([L10n.crumbFocus, L10n.crumbDnd, L10n.crumbTurningOn, L10n.crumbRunImmediately])
            }
            StepRow(n: 3, title: L10n.stepsAddURL) {
                urlRow("\(AppInfo.urlScheme)://on")
            }
            StepRow(n: 4, title: L10n.stepsRepeatOff) {
                urlRow("\(AppInfo.urlScheme)://off")
            }
            Text(L10n.stepsRequirement)
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func urlRow(_ url: String) -> some View {
        HStack(spacing: 8) {
            Text(url).font(.system(.body, design: .monospaced)).textSelection(.enabled)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.06)))
            Button(copied.last == url ? L10n.stepsCopied : L10n.stepsCopy) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(url, forType: .string)
                copied.last = url
            }
            .controlSize(.small)
        }
    }

    private func openShortcuts() {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.shortcuts") {
            NSWorkspace.shared.openApplication(at: url, configuration: .init())
        }
    }
}

private final class CopyFeedback: ObservableObject {
    @Published var last: String?
}

private struct StepRow<Content: View>: View {
    let n: Int
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(n)").font(.caption.bold()).foregroundStyle(.white)
                .frame(width: 20, height: 20).background(Circle().fill(Color.indigo))
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.callout.weight(.medium))
                HStack(spacing: 8) { content }
            }
        }
    }
}

/// 例如：快捷指令 › 自动化 › +
private struct Crumbs: View {
    let items: [String]
    init(_ items: [String]) { self.items = items }

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(items.enumerated()), id: \.offset) { i, item in
                if i > 0 {
                    Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.tertiary)
                }
                Text(item).font(.caption.weight(.medium))
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Color.indigo.opacity(0.12)))
                    .foregroundStyle(Color.indigo)
                    .fixedSize()
            }
        }
    }
}
