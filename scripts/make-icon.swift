// 生成 App 图标：月亮下面静静停在 Dock 上的三个图标。
// 用法：swiftc -O scripts/make-icon.swift -o build/make-icon && build/make-icon Resources/Bundle/AppIcon.icns
import AppKit
import SwiftUI

let out = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.icns")

func c(_ hex: UInt32) -> Color {
    Color(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
}

/// 月牙：整圆减去错位的圆（真正挖空，不依赖背景色）。
struct Crescent: Shape {
    func path(in rect: CGRect) -> Path {
        let moon = Path(ellipseIn: rect)
        let d = rect.width * 0.86
        let bite = Path(ellipseIn: CGRect(x: rect.midX - d / 2 + rect.width * 0.31,
                                          y: rect.midY - d / 2 - rect.width * 0.18, width: d, height: d))
        return moon.subtracting(bite)
    }
}

/// 1024 画布；按 macOS 图标网格，主体是居中的 824×824 圆角方块。
struct Icon: View {
    var body: some View {
        let bg = c(0x3C3489)
        ZStack {
            RoundedRectangle(cornerRadius: 185, style: .continuous)
                .fill(LinearGradient(colors: [c(0x4A41A8), bg], startPoint: .top, endPoint: .bottom))
                .frame(width: 824, height: 824)
                .shadow(color: .black.opacity(0.28), radius: 14, y: 10)
            // 月亮：亮圆 + 背景色圆错位遮住
            Crescent().fill(c(0xCECBF6)).frame(width: 250, height: 250)
                .offset(x: 10, y: -170)
            // Dock 架子
            RoundedRectangle(cornerRadius: 30, style: .continuous).fill(c(0x7F77DD))
                .frame(width: 600, height: 60).offset(y: 230)
            // 三个安静的图标
            HStack(spacing: 44) {
                tile(c(0xAFA9EC))
                tile(c(0xEEEDFE))
                tile(c(0xAFA9EC))
            }
            .offset(y: 110)
        }
        .frame(width: 1024, height: 1024)
    }

    func tile(_ color: Color) -> some View {
        RoundedRectangle(cornerRadius: 34, style: .continuous).fill(color).frame(width: 150, height: 150)
    }
}

MainActor.assumeIsolated {
    let fm = FileManager.default
    let iconset = fm.temporaryDirectory.appendingPathComponent("AppIcon-\(getpid()).iconset")
    try? fm.removeItem(at: iconset)
    try! fm.createDirectory(at: iconset, withIntermediateDirectories: true)
    for base in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let px = base * scale
            let r = ImageRenderer(content: Icon())
            r.scale = CGFloat(px) / 1024
            let rep = NSBitmapImageRep(cgImage: r.cgImage!)
            let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
            try! rep.representation(using: .png, properties: [:])!.write(to: iconset.appendingPathComponent(name))
        }
    }
    // 另存一张 512 预览图，方便查看
    try? fm.removeItem(at: out.deletingPathExtension().appendingPathExtension("png"))
    try! fm.copyItem(at: iconset.appendingPathComponent("icon_256x256@2x.png"),
                     to: out.deletingPathExtension().appendingPathExtension("png"))
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
    p.arguments = ["-c", "icns", iconset.path, "-o", out.path]
    try! p.run(); p.waitUntilExit()
    try? fm.removeItem(at: iconset)
    print(p.terminationStatus == 0 ? "wrote \(out.path)" : "iconutil failed")
}
