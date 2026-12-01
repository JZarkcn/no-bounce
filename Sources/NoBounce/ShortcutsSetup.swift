import AppKit
import SwiftUI

/// “跟专注模式联动”的分步说明：每一步用“面包屑”标出要点的地方，欢迎窗口和设置页共用。
struct ShortcutsSetupSteps: View {
    @StateObject private var copied = CopyFeedback()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            StepRow(n: 1, title: tr("Open Shortcuts and add an automation", "打开“快捷指令”，新建自动化")) {
                Crumbs([tr("Shortcuts", "快捷指令"), tr("Automation", "自动化"), "+"])
                Button(tr("Open Shortcuts", "打开“快捷指令”"), action: openShortcuts)
                    .controlSize(.small)
            }
            StepRow(n: 2, title: tr("Pick the Focus and when it runs", "选专注模式和触发时机")) {
                Crumbs([tr("Focus", "专注模式"), tr("Do Not Disturb", "勿扰模式"),
                        tr("When Turning On", "打开时"), tr("Run Immediately", "立即运行")])
            }
            StepRow(n: 3, title: tr("Add “Open URLs” with this link", "添加“打开 URL”，填这个链接")) {
                urlRow("\(AppInfo.urlScheme)://on")
            }
            StepRow(n: 4, title: tr("Repeat for “When Turning Off” with", "再建一个“关闭时”，填")) {
                urlRow("\(AppInfo.urlScheme)://off")
            }
            Text(tr("Needs macOS 26 or later. Works with any Focus, not just Do Not Disturb.",
                    "需要 macOS 26 或更新。任何专注模式都可以，不限于勿扰。"))
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func urlRow(_ url: String) -> some View {
        HStack(spacing: 8) {
            Text(url).font(.system(.body, design: .monospaced)).textSelection(.enabled)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.06)))
            Button(copied.last == url ? tr("Copied", "已复制") : tr("Copy", "复制")) {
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
