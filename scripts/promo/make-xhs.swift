// 用宣传视频的帧拼小红书配图（3:4，1080×1440）。
// 用法：build/promo/make-promo build/xhs frame 6.6 7.9 8.3 11.4
//      swift scripts/promo/make-xhs.swift build/xhs
import AppKit
import CoreText

let dir = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "build/xhs")
let W = 1080, H = 1440
let ink = CGColor(srgbRed: 0x26/255, green: 0x21/255, blue: 0x5c/255, alpha: 1)
let paper = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)

func load(_ path: String) -> CGImage {
    let url = path.hasPrefix("/") || path.hasPrefix("docs") ? URL(fileURLWithPath: path) : dir.appendingPathComponent(path)
    let src = CGImageSourceCreateWithURL(url as CFURL, nil)!
    return CGImageSourceCreateImageAtIndex(src, 0, nil)!
}

/// 取图片某点颜色（用于让底色和视频背景一致）
func pixel(_ img: CGImage, _ x: Int, _ y: Int) -> CGColor {
    let ctx = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                        space: CGColorSpaceCreateDeviceRGB(),
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(img, in: CGRect(x: -x, y: -(img.height - 1 - y), width: img.width, height: img.height))
    let p = ctx.data!.assumingMemoryBound(to: UInt8.self)
    return CGColor(srgbRed: CGFloat(p[0]) / 255, green: CGFloat(p[1]) / 255, blue: CGFloat(p[2]) / 255, alpha: 1)
}

final class Canvas {
    let ctx: CGContext
    init(bg: CGColor) {
        ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        // y 向下
        ctx.translateBy(x: 0, y: CGFloat(H)); ctx.scaleBy(x: 1, y: -1)
        ctx.setFillColor(bg); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
    }
    /// 把 img 的 crop 区域（像素，y 向下）画到 dst
    func image(_ img: CGImage, crop: CGRect, dst: CGRect, radius: CGFloat = 28) {
        let c = img.cropping(to: crop)!
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: dst, cornerWidth: radius, cornerHeight: radius, transform: nil))
        ctx.clip()
        ctx.translateBy(x: dst.minX, y: dst.maxY); ctx.scaleBy(x: 1, y: -1)
        ctx.interpolationQuality = .high
        ctx.draw(c, in: CGRect(origin: .zero, size: dst.size))
        ctx.restoreGState()
    }
    /// 居中多行文字，返回底边 y
    @discardableResult
    func text(_ s: String, size: CGFloat, y: CGFloat, color: CGColor = ink, weight: String = "PingFangSC-Semibold", lineGap: CGFloat = 1.18) -> CGFloat {
        let font = CTFontCreateWithName(weight as CFString, size, nil)
        var yy = y
        for line in s.split(separator: "\n") {
            let a = NSAttributedString(string: String(line), attributes: [
                .init(kCTFontAttributeName as String): font,
                .init(kCTForegroundColorAttributeName as String): color,
            ])
            let l = CTLineCreateWithAttributedString(a)
            let w = CTLineGetTypographicBounds(l, nil, nil, nil)
            ctx.saveGState()
            ctx.textMatrix = .identity
            ctx.translateBy(x: (CGFloat(W) - CGFloat(w)) / 2, y: yy + size)
            ctx.scaleBy(x: 1, y: -1)
            CTLineDraw(l, ctx)
            ctx.restoreGState()
            yy += size * lineGap
        }
        return yy
    }
    func pill(_ s: String, size: CGFloat, center: CGPoint, fill: CGColor, color: CGColor) {
        let font = CTFontCreateWithName("PingFangSC-Semibold" as CFString, size, nil)
        let a = NSAttributedString(string: s, attributes: [
            .init(kCTFontAttributeName as String): font,
            .init(kCTForegroundColorAttributeName as String): color,
        ])
        let l = CTLineCreateWithAttributedString(a)
        let w = CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil))
        let r = CGRect(x: center.x - w / 2 - size * 0.7, y: center.y - size * 0.85, width: w + size * 1.4, height: size * 1.7)
        ctx.setFillColor(fill)
        ctx.addPath(CGPath(roundedRect: r, cornerWidth: r.height / 2, cornerHeight: r.height / 2, transform: nil))
        ctx.fillPath()
        ctx.saveGState()
        ctx.textMatrix = .identity
        ctx.translateBy(x: r.minX + size * 0.7, y: center.y + size * 0.36)
        ctx.scaleBy(x: 1, y: -1)
        CTLineDraw(l, ctx)
        ctx.restoreGState()
    }
    func save(_ name: String) {
        let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
        try! rep.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent(name))
        print("wrote", name)
    }
}

let zoom = load("frame-6.6.png")
let before = load("frame-7.9.png")
let after = load("frame-8.3.png")
let end = load("frame-11.4.png")
let blue = pixel(zoom, 20, 20)
let endBG = pixel(end, 20, 20)
let red = CGColor(srgbRed: 0.93, green: 0.27, blue: 0.27, alpha: 1)
let purple = CGColor(srgbRed: 0x53/255, green: 0x4a/255, blue: 0xb7/255, alpha: 1)

// 1. 封面：开会共享屏幕，Dock 一直跳
do {
    let c = Canvas(bg: blue)
    c.text("开会共享屏幕", size: 112, y: 120, weight: "PingFangSC-Semibold")
    c.text("Dock 图标一直跳", size: 112, y: 262, color: paper)
    // 去掉视频里的英文字幕，只留显示器
    let crop = CGRect(x: 100, y: 90, width: 1720, height: 990)
    let h = 1000 * crop.height / crop.width
    c.image(zoom, crop: crop, dst: CGRect(x: 40, y: 500, width: 1000, height: h))
    c.pill("全会议室都看见了", size: 46, center: CGPoint(x: 540, y: 1270), fill: ink, color: paper)
    c.save("xhs-1-cover.png")
}

// 2. 点一下前后
do {
    let c = Canvas(bg: blue)
    c.text("菜单栏点一下", size: 104, y: 90)
    c.text("立刻安静", size: 104, y: 214, color: paper)
    let crop = CGRect(x: 0, y: 60, width: 1920, height: 960)
    c.image(before, crop: crop, dst: CGRect(x: 60, y: 420, width: 960, height: 480))
    c.image(after, crop: crop, dst: CGRect(x: 60, y: 930, width: 960, height: 480))
    c.pill("点之前", size: 40, center: CGPoint(x: 190, y: 480), fill: red, color: paper)
    c.pill("点之后", size: 40, center: CGPoint(x: 190, y: 990), fill: purple, color: paper)
    c.save("xhs-2-click.png")
}

// 3. 结尾：图标被拉住 + 名字
do {
    let c = Canvas(bg: endBG)
    let crop = CGRect(x: 360, y: 180, width: 1200, height: 660)
    c.image(end, crop: crop, dst: CGRect(x: 0, y: 260, width: 1080, height: 594), radius: 0)
    c.text("静坞 No Bounce", size: 104, y: 900, color: purple)
    c.text("让 Dock 图标别再跳", size: 56, y: 1050)
    c.pill("免费 · 开源 · 中英文", size: 44, center: CGPoint(x: 540, y: 1250), fill: purple, color: paper)
    c.save("xhs-3-name.png")
}

// 4. 设置：打开 App 时的跳动也能关
do {
    let c = Canvas(bg: blue)
    c.text("打开 App 时的跳动", size: 96, y: 120)
    c.text("也能一起关", size: 96, y: 240, color: paper)
    let shot = load("docs/screenshots/zh/settings-general.png")
    let crop = CGRect(x: 20, y: 20, width: 480, height: 270)
    c.image(shot, crop: crop, dst: CGRect(x: 60, y: 480, width: 960, height: 540), radius: 32)
    c.pill("菜单栏右键也能直接勾选", size: 44, center: CGPoint(x: 540, y: 1180), fill: ink, color: paper)
    c.save("xhs-4-settings.png")
}
