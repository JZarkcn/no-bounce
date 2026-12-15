import AppKit
import SwiftUI

/// 打赏：英文界面直接打开网页（Buy Me a Coffee / Ko-fi，对方不用注册，Apple Pay 或银行卡即可）；
/// 中文界面如果打包时放了收款码（Resources/tip-qr.png），就弹一个小窗口，手机扫一下就行。
/// 两样都没配置时，菜单里不显示这一项。
enum TipJar {
    /// 打赏网页（Buy Me a Coffee 或 Ko-fi 的个人页），留空就不显示菜单项
    static let webURL = "https://buymeacoffee.com/jzarkcn.sg"

    static var url: URL? { webURL.isEmpty ? nil : URL(string: webURL) }

    static var qrImage: NSImage? {
        guard let path = Bundle.main.path(forResource: "tip-qr", ofType: "png") else { return nil }
        return NSImage(contentsOfFile: path)
    }

    static var isAvailable: Bool { url != nil || qrImage != nil }

    /// 中文用户优先看收款码，否则打开网页。
    static var prefersQR: Bool { qrImage != nil && (L10n.isChinese || url == nil) }
}

struct TipView: View {
    let image: NSImage
    var openWeb: (() -> Void)?

    var body: some View {
        VStack(spacing: 14) {
            Text(L10n.tipThanks).font(.title3.bold())
            Image(nsImage: image)
                .resizable().interpolation(.none).scaledToFit()
                .frame(width: 220, height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(L10n.tipScan)
                .font(.callout).foregroundStyle(.secondary)
            if let openWeb {
                Button(L10n.tipCard, action: openWeb)
                    .buttonStyle(.link)
            }
        }
        .padding(24)
        .frame(width: 320)
    }
}
