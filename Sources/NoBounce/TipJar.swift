import AppKit
import SwiftUI

/// 打赏：英文界面直接打开网页（Buy Me a Coffee / Ko-fi，对方不用注册，Apple Pay 或银行卡即可）；
/// 中文界面如果打包时放了收款码（Resources/tip-qr.png），就弹一个小窗口，手机扫一下就行。
/// 两样都没配置时，菜单里不显示这一项。
enum TipJar {
    /// 发布前填上，例如 "https://buymeacoffee.com/xxx" 或 "https://ko-fi.com/xxx"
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
            Text(tr("Thanks for the coffee ☕", "谢谢你的咖啡 ☕")).font(.title3.bold())
            Image(nsImage: image)
                .resizable().interpolation(.none).scaledToFit()
                .frame(width: 220, height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(tr("Scan with your phone. Any amount helps.", "用手机微信或支付宝扫一扫，金额随意。"))
                .font(.callout).foregroundStyle(.secondary)
            if let openWeb {
                Button(tr("Pay by card instead", "用银行卡 / Apple Pay 支付"), action: openWeb)
                    .buttonStyle(.link)
            }
        }
        .padding(24)
        .frame(width: 320)
    }
}
