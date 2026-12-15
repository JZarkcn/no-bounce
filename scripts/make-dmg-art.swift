// 生成 DMG 安装窗口背景图与安装指南里的示意图。
// 用法：swiftc -O scripts/make-dmg-art.swift -o build/make-dmg-art && build/make-dmg-art <输出目录>
// 产物：background.png / background@2x.png（720×480 窗口，中英双语），blocked-en/zh/ja.png、security-en/zh/ja.png（指南示意图，@2x）
import AppKit
import SwiftUI

let outDir = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")
let appName = "No Bounce"

// 颜色
let ink = Color(red: 0.15, green: 0.13, blue: 0.36)          // 深靛蓝文字
let indigo = Color(red: 0.33, green: 0.29, blue: 0.72)        // #534AB7
let midIndigo = Color(red: 0.50, green: 0.47, blue: 0.87)     // #7F77DD，Finder 标签底：深浅模式文字都看得清
let paper = Color(red: 0.96, green: 0.96, blue: 0.99)
let alertRed = Color(red: 0.89, green: 0.29, blue: 0.29)

// MARK: - 文案（示意图要和对应语言的 macOS 界面一致）

// 日文按 macOS 日文界面的措辞写，发布前请用日文系统核对一次。
struct Copy {
    let lang: String   // en / zh / ja
    func t(_ en: String, _ zh: String, _ ja: String) -> String { lang == "zh" ? zh : lang == "ja" ? ja : en }
    var notOpened: String { t("“\(appName)” Not Opened", "未打开“\(appName)”", "“\(appName)”は開かれませんでした") }
    var cantVerify: String {
        t("Apple could not verify “\(appName)” is free of malware that may harm your Mac or compromise your privacy.",
          "Apple 无法验证“\(appName)”是否包含可能危害 Mac 安全或泄漏隐私的恶意软件。",
          "Apple は、“\(appName)”に Mac に損害を与えたりプライバシーを侵害したりする可能性のあるマルウェアが含まれていないことを検証できませんでした。")
    }
    var done: String { t("Done", "完成", "完了") }
    var trash: String { t("Move to Trash", "移到废纸篓", "ゴミ箱に入れる") }
    var privacy: String { t("Privacy & Security", "隐私与安全性", "プライバシーとセキュリティ") }
    var scrollDown: String { t("Scroll to the bottom", "往下滚到底", "一番下までスクロール") }
    var security: String { t("Security", "安全性", "セキュリティ") }
    var allowFrom: String { t("Allow applications from", "允许以下来源的应用程序", "アプリケーションの実行許可") }
    var knownDevs: String { t("App Store & Known Developers", "App Store 与已知开发者", "App Store と既知のデベロッパ") }
    var blocked: String { t("“\(appName)” was blocked to protect your Mac.", "已阻止“\(appName)”以保护 Mac。", "“\(appName)”は Mac を保護するためにブロックされました。") }
    var openAnyway: String { t("Open Anyway", "仍要打开", "このまま開く") }
    var thenPassword: String {
        t("After “Open Anyway”, enter your Mac password, then click “Open”.",
          "点“仍要打开”后，输入开机密码，再点“打开”。",
          "「このまま開く」をクリックしたら Mac のパスワードを入力し、「開く」をクリックします。")
    }
}

// MARK: - 示意图：首次打开被拦截的系统提示

struct BlockedDialogMock: View {
    let c: Copy
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.shield.fill")
                .font(.system(size: 30)).foregroundStyle(.orange)
            Text(c.notOpened).font(.system(size: 13, weight: .bold))
            Text(c.cantVerify)
                .font(.system(size: 10.5)).multilineTextAlignment(.center)
                .foregroundStyle(.secondary).frame(width: 210)
            VStack(spacing: 6) {
                Text(c.done).font(.system(size: 12, weight: .medium))
                    .frame(width: 200, height: 26)
                    .background(RoundedRectangle(cornerRadius: 7).fill(Color.accentColor))
                    .foregroundStyle(.white)
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(alertRed, lineWidth: 3).padding(-4))
                Text(c.trash).font(.system(size: 12))
                    .frame(width: 200, height: 26)
                    .background(RoundedRectangle(cornerRadius: 7).fill(Color.black.opacity(0.07)))
            }
            .padding(.top, 4)
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.black.opacity(0.12)))
        .environment(\.colorScheme, .light)
    }
}

// MARK: - 示意图：系统设置 → 隐私与安全性 → 安全性

struct SecurityMock: View {
    let c: Copy
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "hand.raised.fill").foregroundStyle(.white)
                    .font(.system(size: 10)).frame(width: 18, height: 18)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Color.blue))
                Text(c.privacy).font(.system(size: 12, weight: .bold))
                Spacer()
                Text(c.scrollDown).font(.system(size: 10)).foregroundStyle(.secondary)
                Image(systemName: "arrow.down").font(.system(size: 10)).foregroundStyle(.secondary)
            }
            .padding(.bottom, 8)
            Text(c.security).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                .padding(.bottom, 5)
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(c.allowFrom).font(.system(size: 11))
                    Spacer()
                    Text(c.knownDevs).font(.system(size: 10.5)).foregroundStyle(.secondary).fixedSize()
                }
                .padding(.horizontal, 10).padding(.vertical, 8)
                Divider()
                HStack(spacing: 8) {
                    Text(c.blocked).font(.system(size: 11))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    OpenAnywayButton(label: c.openAnyway)
                }
                .padding(.horizontal, 10).padding(.vertical, 9)
            }
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.black.opacity(0.08)))
            Text(c.thenPassword)
                .font(.system(size: 10.5)).foregroundStyle(.secondary).padding(.top, 7)
        }
        .padding(14)
        .frame(width: 380)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(white: 0.95)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.black.opacity(0.1)))
        .environment(\.colorScheme, .light)
    }
}

struct OpenAnywayButton: View {
    let label: String
    var size: CGFloat = 11
    var body: some View {
        let text = Text(label).font(.system(size: size, weight: .semibold))
            .padding(.horizontal, 10).padding(.vertical, 4)
        let plate = RoundedRectangle(cornerRadius: 6)
        let ring = RoundedRectangle(cornerRadius: 9).stroke(alertRed, lineWidth: 3).padding(-5)
        return text
            .background(plate.fill(Color.white))
            .overlay(plate.stroke(Color.black.opacity(0.15)))
            .overlay(ring)
            .environment(\.colorScheme, .light)
    }
}

// MARK: - DMG 窗口背景（720×480，双语：英文在上，中文在下）

struct StepLine: View {
    let n: String, en: String, zh: String
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(n).font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
                .frame(width: 18, height: 18).background(Circle().fill(indigo))
            VStack(alignment: .leading, spacing: 1) {
                Text(en).font(.system(size: 12)).foregroundStyle(ink)
                Text(zh).font(.system(size: 11)).foregroundStyle(ink.opacity(0.7))
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// 图标文字由 Finder 绘制：浅色模式黑字、深色模式白字。凡是放图标的区域都用中等亮度的紫色，
/// 两种文字都能看清（对比度约 3.8 / 5.6），这样不依赖图标文字的精确位置。
struct Background: View {
    static let size = CGSize(width: 720, height: 480)
    // 与 scripts/dmg-settings.py 中的图标坐标一致（图标中心）
    static let appPos = CGPoint(x: 200, y: 112)
    static let appsPos = CGPoint(x: 520, y: 112)
    static let guidePos = CGPoint(x: 85, y: 392)
    static let split: CGFloat = 212

    var body: some View {
        ZStack(alignment: .topLeading) {
            paper
            Rectangle().fill(midIndigo).frame(width: 720, height: Background.split)
            VStack(spacing: 2) {
                Text("① Drag \(appName) to Applications").font(.system(size: 16, weight: .bold))
                Text("把 \(appName) 拖到“应用程序”").font(.system(size: 12, weight: .medium)).opacity(0.85)
            }
            .foregroundStyle(.white).position(x: 360, y: 32)
            Image(systemName: "arrow.right").font(.system(size: 42, weight: .bold))
                .foregroundStyle(.white).position(x: 360, y: 112)

            // 下半左：安装指南
            Rectangle().fill(midIndigo).frame(width: 170, height: 480 - Background.split)
                .offset(y: Background.split)
            VStack(spacing: 3) {
                Text("Open the guide").font(.system(size: 13, weight: .bold))
                Text("先双击安装指南").font(.system(size: 11, weight: .medium)).opacity(0.85)
                Image(systemName: "arrow.down").font(.system(size: 18, weight: .bold)).padding(.top, 2)
            }
            .foregroundStyle(.white).position(x: 85, y: 290)

            // 下半右：步骤 + “仍要打开”按钮示意
            VStack(spacing: 1) {
                Text("② Blocked the first time? Allow it once").font(.system(size: 14, weight: .bold))
                Text("第一次打开被拦住？放行一次就好").font(.system(size: 11, weight: .medium)).opacity(0.75)
            }
            .foregroundStyle(ink).position(x: 445, y: 240)
            VStack(alignment: .leading, spacing: 9) {
                StepLine(n: "1", en: "Double-click \(appName) in Applications, then click Done.",
                         zh: "在“应用程序”里双击 \(appName)，点“完成”。")
                StepLine(n: "2", en: "Open the guide on the left and click its Privacy & Security button.",
                         zh: "打开左边的安装指南，点里面的“隐私与安全性”按钮。")
                StepLine(n: "3", en: "Scroll down, click Open Anyway, enter your password.",
                         zh: "滚到最下面，点“仍要打开”，输入密码。")
            }
            .frame(width: 330, alignment: .leading)
            .position(x: 360, y: 352)
            VStack(spacing: 14) {
                OpenAnywayButton(label: "Open Anyway", size: 12)
                OpenAnywayButton(label: "仍要打开", size: 12)
            }
            .position(x: 628, y: 352)
        }
        .frame(width: Background.size.width, height: Background.size.height)
    }
}

// MARK: - 渲染

@MainActor func save<V: View>(_ view: V, _ name: String, scale: CGFloat) {
    let r = ImageRenderer(content: view)
    r.scale = scale
    guard let cg = r.cgImage else { fatalError("render failed: \(name)") }
    let rep = NSBitmapImageRep(cgImage: cg)
    try! rep.representation(using: .png, properties: [:])!.write(to: outDir.appendingPathComponent(name))
    print("wrote \(name) \(cg.width)x\(cg.height)")
}

MainActor.assumeIsolated {
    try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
    save(Background(), "background.png", scale: 1)
    save(Background(), "background@2x.png", scale: 2)
    for lang in ["en", "zh", "ja"] {
        save(BlockedDialogMock(c: Copy(lang: lang)).padding(10), "blocked-\(lang).png", scale: 2)
        save(SecurityMock(c: Copy(lang: lang)).padding(10), "security-\(lang).png", scale: 2)
    }
}
