// No Bounce 宣传短片渲染器：逐帧用 CoreGraphics 画，AVAssetWriter 编成 H.264 MP4，再出一个 README 用的 GIF。
// 用法：swiftc -O scripts/promo/make-promo.swift -o build/promo/make-promo && build/promo/make-promo <输出目录> [lang=en|zh|ja] [frame <秒>...] [nogif]
//   frame 模式只导出指定时刻的 PNG，用来检查画面。
// Dock 跳动节奏：读 <输出目录>/bounce.json（由 measure-bounce.swift 从真实录屏测得），没有就用默认值。
import AppKit
import AVFoundation
import CoreText
import ImageIO
import UniformTypeIdentifiers

// MARK: - 画布与时间线

let W: CGFloat = 1920, H: CGFloat = 1080
let FPS = 60
let DURATION = 13.0

enum T {
    static let bounceStart = 0.35          // 第一秒内就开始跳，抓眼球
    static let zoomScene = 3.7             // 切到视频会议
    static let camIn = 7.3                 // 镜头推向菜单栏
    static let click = 8.05                // 点击
    static let camOut = 8.35               // 镜头拉回
    static let endCard = 9.7               // 结尾
}

// MARK: - 跳动节奏（与 Dock 一致）

struct Hop: Decodable { var d: Double; var h: Double }   // 一跳：时长（秒）、高度（图标高度的倍数）

/// 实测（build/promo/bounce.json，来自真实录屏）：每 2 秒一组，一组三跳，一跳比一跳低一半，
/// 每跳是对称的抛物线（上升减速、下降加速）。
struct BounceProfile: Decodable {
    var groupPeriod: Double = 2.0
    var hops: [Hop] = [Hop(d: 0.505, h: 1.325), Hop(d: 0.33, h: 0.65), Hop(d: 0.205, h: 0.325)]
    var first: Hop { hops[0] }
}

let outDir = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "build/promo")

/// 画面里的文字：lang=en（默认）/ zh / ja。字幕只进 MP4，GIF 不带（README 里太小看不清）。
struct PromoCopy {
    var caption1, caption2, caption3: String
    var focus, normal, sharing: String
    var tagline, chip: String
    var subs: [(Double, Double, String)]
    var suffix: String

    static func forLang(_ lang: String) -> PromoCopy {
        let url = "github.com/JZarkcn/no-bounce   ·   "
        let cue1 = (0.45, 3.55), cue2 = (3.85, 7.2), cue3 = (7.45, 9.55)
        switch lang {
        case "zh":
            return PromoCopy(caption1: "正在专心写代码。", caption2: "正在共享屏幕。", caption3: "点一下，安静了。",
                             focus: "专注", normal: "自由", sharing: "你正在共享屏幕",
                             tagline: "静坞：专注时，Dock 图标不再跳。", chip: url + "免费开源",
                             subs: [(cue1.0, cue1.1, "正在写代码，聊天软件的图标在 Dock 里一直跳。"),
                                    (cue2.0, cue2.1, "开会共享屏幕，所有人都看着它跳。"),
                                    (cue3.0, cue3.1, "在菜单栏点一下，切到专注，马上就不跳了。")],
                             suffix: "-zh")
        case "ja":
            return PromoCopy(caption1: "コーディングに集中。", caption2: "画面共有中。", caption3: "ワンクリックで静かに。",
                             focus: "集中", normal: "通常", sharing: "画面を共有しています",
                             tagline: "集中したいとき、Dock のアイコンを跳ねさせない。", chip: url + "無料・オープンソース",
                             subs: [(cue1.0, cue1.1, "コーディング中、チャットアプリのアイコンが Dock で跳ね続ける。"),
                                    (cue2.0, cue2.1, "会議で画面共有中。跳ねているのがみんなに見えてしまう。"),
                                    (cue3.0, cue3.1, "メニューバーをワンクリックして集中へ。すぐに止まる。")],
                             suffix: "-ja")
        default:
            return PromoCopy(caption1: "Deep in code.", caption2: "Sharing your screen.", caption3: "One click. Silence.",
                             focus: "Focus", normal: "Normal", sharing: "You're sharing your screen",
                             tagline: "Stop Dock icons bouncing while you focus.", chip: url + "free & open source",
                             subs: [(cue1.0, cue1.1, "You're coding. A chat app keeps bouncing in the Dock."),
                                    (cue2.0, cue2.1, "In a meeting, sharing your screen. Everyone sees it bounce."),
                                    (cue3.0, cue3.1, "One click in the menu bar switches to Focus. The bouncing stops.")],
                             suffix: "")
        }
    }
}
let lang = CommandLine.arguments.first { $0.hasPrefix("lang=") }.map { String($0.dropFirst(5)) } ?? "en"
let copy = PromoCopy.forLang(lang)
var showSubs = true
let profile: BounceProfile = {
    let url = outDir.appendingPathComponent("bounce.json")
    if let d = try? Data(contentsOf: url), let p = try? JSONDecoder().decode(BounceProfile.self, from: d) {
        print("bounce profile from bounce.json:", p.groupPeriod, p.hops.map { ($0.d, $0.h) }); return p
    }
    print("bounce profile: built-in (same measured values)"); return BounceProfile()
}()

/// 返回离地高度（单位：图标高度）。t 从一组跳动开始算起。
func bounceHeight(_ t: Double) -> Double {
    guard t >= 0 else { return 0 }
    var p = t.truncatingRemainder(dividingBy: profile.groupPeriod)
    for hop in profile.hops {
        if p < hop.d {
            let u = p / hop.d
            return 4 * u * (1 - u) * hop.h      // 对称抛物线，u = 0.5 时最高
        }
        p -= hop.d
    }
    return 0
}

// MARK: - 颜色

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}
let C = (
    yellow: rgb(0xFFD84D), coral: rgb(0xFF7A59), mint: rgb(0x4FD1A5), sky: rgb(0x6FB7FF),
    indigo: rgb(0x534AB7), midIndigo: rgb(0x7F77DD), ink: rgb(0x1F1A3D), paper: rgb(0xF6F5FC),
    editor: rgb(0x1E1B3A), editorLine: rgb(0x2C2852), white: rgb(0xFFFFFF), red: rgb(0xFF3B30),
    green: rgb(0x34C759), zoomGreen: rgb(0x2DD36F), pink: rgb(0xFF8FC7), rope: rgb(0xC8902E)
)

// MARK: - 小工具

func clamp(_ x: Double, _ a: Double = 0, _ b: Double = 1) -> Double { min(max(x, a), b) }
func prog(_ t: Double, _ a: Double, _ b: Double) -> Double { clamp((t - a) / (b - a)) }
func easeOut(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
func easeInOut(_ x: Double) -> Double { x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
func backOut(_ x: Double) -> Double { let c1 = 1.70158, c3 = c1 + 1; return 1 + c3 * pow(x - 1, 3) + c1 * pow(x - 1, 2) }
func lerp(_ a: CGFloat, _ b: CGFloat, _ x: Double) -> CGFloat { a + (b - a) * CGFloat(x) }

/// 可复现的伪随机：手绘线条的“抖动”，每 1/10 秒换一次，看起来像逐帧手绘。
func noise(_ i: Int, _ seed: Int, _ t: Double) -> CGFloat {
    let frame = Int(t * 10)
    var x = UInt64(truncatingIfNeeded: i &* 73856093 ^ seed &* 19349663 ^ frame &* 83492791)
    x ^= x >> 33; x &*= 0xff51afd7ed558ccd; x ^= x >> 33
    return CGFloat(Double(x % 10000) / 10000 - 0.5)
}

// MARK: - 绘图

final class Canvas {
    let ctx: CGContext
    var t: Double = 0
    init(_ ctx: CGContext) { self.ctx = ctx }

    func fill(_ r: CGRect, _ c: CGColor, radius: CGFloat = 0) {
        ctx.setFillColor(c)
        ctx.addPath(CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil))
        ctx.fillPath()
    }

    func circle(_ c: CGPoint, _ r: CGFloat, _ color: CGColor) {
        ctx.setFillColor(color)
        ctx.fillEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
    }

    /// 荧光笔质感：有宽度、圆头，两遍叠画，轻微抖动。
    func marker(_ pts: [CGPoint], width: CGFloat = 15, color: CGColor = C.ink, seed: Int = 0, closed: Bool = false, jitter: CGFloat = 2.2) {
        guard pts.count > 1 else { return }
        func path(_ pass: Int) -> CGPath {
            let p = CGMutablePath()
            for (i, q) in pts.enumerated() {
                let dx = noise(i, seed * 7 + pass, t) * jitter, dy = noise(i + 99, seed * 7 + pass, t) * jitter
                let pt = CGPoint(x: q.x + dx, y: q.y + dy)
                i == 0 ? p.move(to: pt) : p.addLine(to: pt)
            }
            if closed { p.closeSubpath() }
            return p
        }
        ctx.saveGState()
        ctx.setLineCap(.round); ctx.setLineJoin(.round)
        ctx.setStrokeColor(color.copy(alpha: 0.9)!)
        ctx.setLineWidth(width)
        ctx.addPath(path(0)); ctx.strokePath()
        ctx.setStrokeColor(color.copy(alpha: 0.35)!)
        ctx.setLineWidth(width * 0.75)
        ctx.addPath(path(1)); ctx.strokePath()
        ctx.restoreGState()
    }

    func markerCircle(_ c: CGPoint, _ r: CGFloat, width: CGFloat = 15, color: CGColor = C.ink, seed: Int = 0) {
        let n = 40
        let pts = (0...n).map { i -> CGPoint in
            let a = Double(i) / Double(n) * 2 * .pi
            return CGPoint(x: c.x + r * CGFloat(cos(a)), y: c.y + r * CGFloat(sin(a)))
        }
        marker(pts, width: width, color: color, seed: seed, jitter: 1.2)
    }

    func text(_ s: String, size: CGFloat, weight: NSFont.Weight = .bold, color: CGColor = C.ink,
              at p: CGPoint, align: CGFloat = 0, rounded: Bool = true, tracking: CGFloat = 0) {
        var font = NSFont.systemFont(ofSize: size, weight: weight)
        if rounded, let d = font.fontDescriptor.withDesign(.rounded) { font = NSFont(descriptor: d, size: size) ?? font }
        let attr = NSAttributedString(string: s, attributes: [
            .font: font, .foregroundColor: NSColor(cgColor: color)!, .kern: tracking,
        ])
        let line = CTLineCreateWithAttributedString(attr)
        let w = CTLineGetTypographicBounds(line, nil, nil, nil)
        ctx.saveGState()
        ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        ctx.textPosition = CGPoint(x: p.x - CGFloat(w) * align, y: p.y)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    func textWidth(_ s: String, size: CGFloat, weight: NSFont.Weight = .bold) -> CGFloat {
        var font = NSFont.systemFont(ofSize: size, weight: weight)
        if let d = font.fontDescriptor.withDesign(.rounded) { font = NSFont(descriptor: d, size: size) ?? font }
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font]))
        return CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
    }

    func symbol(_ name: String, in r: CGRect, color: CGColor) {
        guard let img = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: r.height, weight: .bold)
                .applying(.init(paletteColors: [NSColor(cgColor: color)!]))) else { return }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
        let s = img.size, k = min(r.width / s.width, r.height / s.height)
        let dr = CGRect(x: r.midX - s.width * k / 2, y: r.midY - s.height * k / 2, width: s.width * k, height: s.height * k)
        img.draw(in: dr, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        NSGraphicsContext.restoreGraphicsState()
    }

    func image(_ img: CGImage, in r: CGRect) {
        ctx.saveGState()
        ctx.translateBy(x: r.minX, y: r.maxY); ctx.scaleBy(x: 1, y: -1)
        ctx.draw(img, in: CGRect(origin: .zero, size: r.size))
        ctx.restoreGState()
    }
}

// MARK: - 素材

let appIcon: CGImage = {
    let candidates = ["Resources/AppIcon.png", "../Resources/AppIcon.png"]
    for p in candidates {
        if let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: p) as CFURL, nil),
           let img = CGImageSourceCreateImageAtIndex(src, 0, nil) { return img }
    }
    fatalError("找不到 Resources/AppIcon.png（请在仓库根目录运行）")
}()

// MARK: - 场景元素

struct Monitor {
    static let rect = CGRect(x: 150, y: 126, width: 1620, height: 820)
    static let screen = rect.insetBy(dx: 18, dy: 18)
    static let menuH: CGFloat = 44
    static let dockIcon: CGFloat = 96
    static let dockY: CGFloat = screen.maxY - 22   // 图标底边（地面）
    static let chatIndex = 3
    static let icons = 6
    static var dockRect: CGRect {
        let gap: CGFloat = 22, w = CGFloat(icons) * dockIcon + CGFloat(icons + 1) * gap
        return CGRect(x: screen.midX - w / 2, y: dockY - dockIcon - 14, width: w, height: dockIcon + 28)
    }
    static func iconRect(_ i: Int, lift: CGFloat = 0) -> CGRect {
        let gap: CGFloat = 22
        let x = dockRect.minX + gap + CGFloat(i) * (dockIcon + gap)
        return CGRect(x: x, y: dockY - dockIcon - lift, width: dockIcon, height: dockIcon)
    }
}

func drawChatIcon(_ cv: Canvas, _ r: CGRect, badge: Int, pop: Double = 0) {
    cv.fill(r, C.green, radius: r.width * 0.23)
    cv.symbol("message.fill", in: r.insetBy(dx: r.width * 0.2, dy: r.width * 0.2), color: C.white)
    if badge > 0 {
        let c = CGPoint(x: r.maxX - 6, y: r.minY + 6)
        cv.circle(c, 24 * CGFloat(1 + 0.35 * sin(pop * .pi)), C.red)
        cv.text("\(badge)", size: 28, weight: .heavy, color: C.white, at: CGPoint(x: c.x, y: c.y + 10), align: 0.5)
    }
}

/// 画屏幕外框、菜单栏、Dock。content 画屏幕内容。
func drawMonitor(_ cv: Canvas, focus: Bool, chatLift: CGFloat, badge: Int, pillPressed: Double, content: () -> Void) {
    let m = Monitor.rect
    cv.fill(m, C.ink, radius: 34)
    cv.ctx.saveGState()
    cv.ctx.addPath(CGPath(roundedRect: Monitor.screen, cornerWidth: 18, cornerHeight: 18, transform: nil))
    cv.ctx.clip()
    content()
    // 菜单栏
    let s = Monitor.screen
    cv.fill(CGRect(x: s.minX, y: s.minY, width: s.width, height: Monitor.menuH), rgb(0xFFFFFF, 0.92))
    cv.symbol("apple.logo", in: CGRect(x: s.minX + 22, y: s.minY + 10, width: 24, height: 24), color: C.ink)
    // 右上角：No Bounce 状态
    let pill = pillRect
    let k = 1 - 0.08 * sin(pillPressed * .pi)
    let pr = CGRect(x: pill.midX - pill.width * k / 2, y: pill.midY - pill.height * k / 2, width: pill.width * k, height: pill.height * k)
    cv.fill(pr, focus ? C.indigo : rgb(0x1F1A3D, 0.08), radius: pr.height / 2)
    cv.symbol(focus ? "moon.fill" : "bell.fill", in: CGRect(x: pr.minX + 12, y: pr.minY + 7, width: 22, height: pr.height - 14),
              color: focus ? C.white : C.ink)
    cv.text(focus ? copy.focus : copy.normal, size: 22, weight: .bold, color: focus ? C.white : C.ink,
            at: CGPoint(x: pr.minX + 42, y: pr.midY + 8))
    cv.text("9:41", size: 22, weight: .semibold, color: C.ink, at: CGPoint(x: s.maxX - 24, y: s.minY + 30), align: 1)
    // Dock
    cv.fill(Monitor.dockRect, rgb(0xFFFFFF, 0.55), radius: 30)
    let colors = [C.sky, C.coral, C.yellow, C.green, C.midIndigo, C.pink]
    for i in 0..<Monitor.icons where i != Monitor.chatIndex {
        let r = Monitor.iconRect(i)
        cv.fill(r, colors[i], radius: r.width * 0.23)
    }
    // 几个占位图标的符号，让它更像 Dock
    let syms = ["globe", "music.note", "folder.fill", "", "chevron.left.forwardslash.chevron.right", "video.fill"]
    for i in 0..<Monitor.icons where i != Monitor.chatIndex {
        let r = Monitor.iconRect(i).insetBy(dx: 26, dy: 26)
        cv.symbol(syms[i], in: r, color: C.white)
    }
    // 运行指示点
    for i in [3, 4, 5] {
        let r = Monitor.iconRect(i)
        cv.circle(CGPoint(x: r.midX, y: Monitor.dockY + 9), 4.5, C.ink)
    }
    let sinceStart = cv.t - T.bounceStart
    let g = sinceStart < 0 ? 9 : sinceStart.truncatingRemainder(dividingBy: profile.groupPeriod)
    var pop = focus ? prog(cv.t, T.click + 0.95, T.click + 1.25) : prog(g, 0, 0.3)
    if pop >= 1 { pop = 0 }
    drawChatIcon(cv, Monitor.iconRect(Monitor.chatIndex, lift: chatLift), badge: badge, pop: pop)
    cv.ctx.restoreGState()
}

let pillRect: CGRect = {
    let s = Monitor.screen
    return CGRect(x: s.maxX - 112 - 140, y: s.minY + 6, width: 136, height: Monitor.menuH - 12)
}()

/// 编辑器：代码行按时间逐行出现（在打字）。
func drawEditor(_ cv: Canvas, in r: CGRect, typed: Double, fontScale: CGFloat = 1) {
    cv.fill(r, C.editor, radius: 14)
    cv.fill(CGRect(x: r.minX, y: r.minY, width: r.width, height: 40 * fontScale), C.editorLine, radius: 14)
    for (i, c) in [C.red, C.yellow, C.green].enumerated() {
        cv.circle(CGPoint(x: r.minX + 26 * fontScale + CGFloat(i) * 24 * fontScale, y: r.minY + 20 * fontScale), 7 * fontScale, c)
    }
    let lines: [(Int, [(CGFloat, CGColor)])] = [
        (0, [(120, C.pink), (180, C.sky)]), (1, [(90, C.mint), (240, C.white), (80, C.yellow)]),
        (1, [(160, C.sky), (130, C.coral)]), (2, [(200, C.white), (90, C.mint)]),
        (2, [(110, C.yellow), (260, C.white)]), (1, [(70, C.pink)]), (0, [(140, C.sky), (110, C.mint)]),
        (1, [(220, C.white), (100, C.coral)]), (2, [(130, C.mint), (160, C.yellow)]), (1, [(90, C.pink), (200, C.white)]),
        (0, [(60, C.sky)]),
    ]
    let lh: CGFloat = 36 * fontScale
    let shown = Int(typed)
    let partial = typed - Double(shown)
    for (n, line) in lines.enumerated() where n <= shown {
        var x = r.minX + 40 * fontScale + CGFloat(line.0) * 48 * fontScale
        let y = r.minY + 70 * fontScale + CGFloat(n) * lh
        cv.text("\(n + 1)", size: 15 * fontScale, weight: .medium, color: rgb(0xFFFFFF, 0.3), at: CGPoint(x: r.minX + 14 * fontScale, y: y + 13 * fontScale), rounded: false)
        let total = line.1.reduce(0) { $0 + $1.0 + 14 } * fontScale
        var budget = n == shown ? total * CGFloat(partial) : total
        for (w, c) in line.1 {
            let ww = min(w * fontScale, budget); if ww <= 0 { break }
            cv.fill(CGRect(x: x, y: y, width: ww, height: 16 * fontScale), c.copy(alpha: 0.85)!, radius: 8 * fontScale)
            x += (w + 14) * fontScale; budget -= (w + 14) * fontScale
        }
        if n == shown, Int(cv.t * 2.5) % 2 == 0 {
            cv.fill(CGRect(x: x - 10 * fontScale + min(0, budget), y: y - 4 * fontScale, width: 4 * fontScale, height: 24 * fontScale), C.white)
        }
    }
}

/// 背影小人坐在屏幕前（荧光笔线条）。distracted 0…1：被跳动吸引，头转向 Dock，冒感叹号。
func drawCoderFromBehind(_ cv: Canvas, distracted: Double, typing: Bool) {
    let base = CGPoint(x: 440, y: 1080)
    let lean = CGFloat(distracted) * 26
    let head = CGPoint(x: base.x + lean, y: 880 + CGFloat(distracted) * 10)
    // 椅背
    cv.fill(CGRect(x: base.x - 120, y: 940, width: 240, height: 160), C.coral, radius: 40)
    // 身体、肩膀
    cv.marker([CGPoint(x: head.x - 4, y: head.y + 70), CGPoint(x: base.x, y: 1060)], width: 22, seed: 1)
    let shoulderY: CGFloat = 975
    cv.marker([CGPoint(x: base.x - 95, y: shoulderY + 25), CGPoint(x: base.x - 60, y: shoulderY), CGPoint(x: base.x + 60, y: shoulderY), CGPoint(x: base.x + 95, y: shoulderY + 25)], width: 22, seed: 2)
    // 手臂伸向键盘（打字时上下动）
    let tap = typing ? CGFloat(sin(cv.t * 26)) * 7 : 0
    cv.marker([CGPoint(x: base.x - 95, y: shoulderY + 25), CGPoint(x: base.x - 150, y: 1010 + tap), CGPoint(x: base.x - 110, y: 945 - tap)], width: 20, seed: 3)
    cv.marker([CGPoint(x: base.x + 95, y: shoulderY + 25), CGPoint(x: base.x + 150, y: 1010 - tap), CGPoint(x: base.x + 110, y: 945 + tap)], width: 20, seed: 4)
    // 头
    cv.circle(head, 62, C.paper)
    cv.markerCircle(head, 62, width: 20, seed: 5)
    // 感叹号
    if distracted > 0.05 {
        let a = CGFloat(distracted)
        let p = CGPoint(x: head.x + 95, y: head.y - 70)
        cv.marker([CGPoint(x: p.x, y: p.y - 40 * a), CGPoint(x: p.x + 4, y: p.y + 10)], width: 16, color: C.red, seed: 6)
        cv.circle(CGPoint(x: p.x + 6, y: p.y + 34), 9 * a, C.red)
        cv.marker([CGPoint(x: p.x + 36, y: p.y - 28 * a), CGPoint(x: p.x + 38, y: p.y + 14)], width: 14, color: C.red, seed: 7)
        cv.circle(CGPoint(x: p.x + 40, y: p.y + 36), 8 * a, C.red)
    }
}

/// 视频会议里的参会者（正面小人头像）。lookDown 0…1：眼睛看向 Dock；calm 时嘴角上扬。
func drawParticipant(_ cv: Canvas, in r: CGRect, bg: CGColor, seed: Int, lookDown: Double, calm: Double, name: String) {
    cv.fill(r, bg, radius: 18)
    let c = CGPoint(x: r.midX, y: r.midY - 10)
    // 肩膀
    cv.marker([CGPoint(x: c.x - 70, y: r.maxY - 10), CGPoint(x: c.x - 50, y: c.y + 62), CGPoint(x: c.x + 50, y: c.y + 62), CGPoint(x: c.x + 70, y: r.maxY - 10)], width: 16, seed: seed)
    cv.circle(c, 44, C.paper)
    cv.markerCircle(c, 44, width: 15, seed: seed + 1)
    let ex = CGFloat(lookDown) * 7, ey = CGFloat(lookDown) * 9
    cv.circle(CGPoint(x: c.x - 15 + ex, y: c.y - 6 + ey), 6, C.ink)
    cv.circle(CGPoint(x: c.x + 15 + ex, y: c.y - 6 + ey), 6, C.ink)
    // 嘴：分心时一条平线 / 放松时笑
    let smile = CGFloat(calm) * 10
    cv.marker([CGPoint(x: c.x - 14, y: c.y + 20), CGPoint(x: c.x, y: c.y + 20 + smile), CGPoint(x: c.x + 14, y: c.y + 20)], width: 7, seed: seed + 2, jitter: 0.8)
    if lookDown > 0.3 && calm < 0.5 {
        cv.text("?", size: 48, weight: .black, color: C.ink.copy(alpha: CGFloat(lookDown))!, at: CGPoint(x: c.x + 62, y: c.y - 18))
    }
    cv.fill(CGRect(x: r.minX + 10, y: r.maxY - 38, width: cv.textWidth(name, size: 17, weight: .semibold) + 20, height: 28), rgb(0x000000, 0.45), radius: 8)
    cv.text(name, size: 17, weight: .semibold, color: C.white, at: CGPoint(x: r.minX + 20, y: r.maxY - 18))
}

/// 场景标题：左上角粗体色块标签。
func caption(_ cv: Canvas, _ s: String, appear: Double, color: CGColor = C.ink, textColor: CGColor = C.white) {
    guard appear > 0 else { return }
    let a = easeOut(appear)
    let w = cv.textWidth(s, size: 44, weight: .heavy) + 48
    let r = CGRect(x: 110 - CGFloat(1 - a) * 40, y: 30, width: w, height: 76)
    cv.ctx.saveGState(); cv.ctx.setAlpha(CGFloat(a))
    cv.fill(r, color, radius: 22)
    cv.text(s, size: 44, weight: .heavy, color: textColor, at: CGPoint(x: r.minX + 24, y: r.midY + 15))
    cv.ctx.restoreGState()
}

// MARK: - 主画面（场景 1–3）

func drawMain(_ cv: Canvas) {
    let t = cv.t
    let focus = t >= T.click + 0.08
    // 跳动：专注后立刻停（Dock 重启，图标直接回到 Dock 上）
    let lift: CGFloat = focus ? 0 : CGFloat(bounceHeight(t - T.bounceStart)) * Monitor.dockIcon
    // 每组跳动来一条新消息；分心反应持续整组，随后慢慢平复
    let sinceStart = t - T.bounceStart
    let g = sinceStart.truncatingRemainder(dividingBy: profile.groupPeriod)
    let groupLen = profile.hops.reduce(0) { $0 + $1.d }
    let distracted: Double = (focus || sinceStart < 0) ? 0
        : min(1, g / 0.12) * (g < groupLen + 0.3 ? 1 : max(0, 1 - (g - groupLen - 0.3) / 0.4))
    let inZoom = t >= T.zoomScene
    let groupsSoFar = sinceStart < 0 ? 0 : Int(sinceStart / profile.groupPeriod) + 1
    let lastBeforeFocus = Int((T.click - T.bounceStart) / profile.groupPeriod) + 1
    let badge = !focus ? groupsSoFar : lastBeforeFocus + (t >= T.click + 0.95 ? 1 : 0)
    let pressed = prog(t, T.click - 0.06, T.click + 0.12)

    // 背景色块
    cv.fill(CGRect(x: 0, y: 0, width: W, height: H), inZoom ? C.sky : C.yellow)

    // 镜头：推向右上角菜单栏，再拉回
    let zin = easeInOut(prog(t, T.camIn, T.camIn + 0.45))
    let zout = easeInOut(prog(t, T.camOut, T.camOut + 0.5))
    let z = zin * (1 - zout)
    let scale = 1 + 1.6 * z
    let focusPt = CGPoint(x: pillRect.midX - 40, y: pillRect.midY + 40)
    cv.ctx.saveGState()
    let screenPt = CGPoint(x: lerp(focusPt.x, W * 0.62, z), y: lerp(focusPt.y, H * 0.36, z))
    cv.ctx.translateBy(x: screenPt.x - focusPt.x * CGFloat(scale), y: screenPt.y - focusPt.y * CGFloat(scale))
    cv.ctx.scaleBy(x: CGFloat(scale), y: CGFloat(scale))

    drawMonitor(cv, focus: focus, chatLift: lift, badge: badge, pillPressed: pressed) {
        let s = Monitor.screen
        if !inZoom {
            cv.fill(s, C.midIndigo)
            let typed = t < T.bounceStart ? 2 + t * 3 : 2 + T.bounceStart * 3 + (t - T.bounceStart) * 0.6
            drawEditor(cv, in: CGRect(x: s.minX + 120, y: s.minY + 80, width: s.width - 240, height: s.height - 260), typed: typed)
        } else {
            // 视频会议：左边是共享出去的屏幕（绿色边框），右边参会者
            cv.fill(s, C.ink)
            let share = CGRect(x: s.minX + 26, y: s.minY + Monitor.menuH + 58, width: s.width * 0.64, height: s.height - Monitor.menuH - 230)
            cv.fill(share.insetBy(dx: -7, dy: -7), C.zoomGreen, radius: 18)
            drawEditor(cv, in: share, typed: 9, fontScale: 0.85)
            // “你正在共享屏幕”
            let label = copy.sharing
            let lw = cv.textWidth(label, size: 22, weight: .bold) + 40
            let lr = CGRect(x: share.midX - lw / 2, y: s.minY + Monitor.menuH + 10, width: lw, height: 38)
            cv.fill(lr, C.zoomGreen, radius: 10)
            cv.text(label, size: 22, weight: .bold, color: C.ink, at: CGPoint(x: lr.midX, y: lr.midY + 8), align: 0.5)
            let colX = share.maxX + 30, colW = s.maxX - 26 - colX
            let tileH = (share.height - 40) / 3
            let look = distracted
            let calm = prog(t, T.click + 0.2, T.click + 0.6)
            let people = [(C.coral, "Ana"), (C.mint, "Ben"), (C.yellow, "Chen")]
            for (i, p) in people.enumerated() {
                let r = CGRect(x: colX, y: share.minY + CGFloat(i) * (tileH + 20), width: colW, height: tileH)
                let stagger = clamp(look * (1.2 - Double(i) * 0.15))
                drawParticipant(cv, in: r, bg: p.0, seed: 30 + i * 5, lookDown: stagger, calm: calm, name: p.1)
            }
        }
    }

    // 鼠标指针：镜头推近后移到状态按钮上点击
    if t > T.camIn + 0.2 && t < T.camOut + 0.6 {
        let mv = easeInOut(prog(t, T.camIn + 0.2, T.click - 0.05))
        let p = CGPoint(x: lerp(pillRect.midX - 520, pillRect.midX + 10, mv), y: lerp(pillRect.midY + 120, pillRect.midY + 4, mv))
        if t >= T.click && t < T.click + 0.35 {
            let rr = CGFloat(prog(t, T.click, T.click + 0.35))
            cv.ctx.setStrokeColor(C.indigo.copy(alpha: 1 - rr)!)
            cv.ctx.setLineWidth(5)
            cv.ctx.strokeEllipse(in: CGRect(x: p.x - 18 - 30 * rr, y: p.y - 18 - 30 * rr, width: 36 + 60 * rr, height: 36 + 60 * rr))
        }
        cv.symbol("cursorarrow", in: CGRect(x: p.x - 4, y: p.y - 2, width: 30, height: 38), color: C.ink)
    }
    cv.ctx.restoreGState()

    // 屏幕前的人（镜头推近时淡出）
    if z < 0.99 {
        cv.ctx.saveGState()
        cv.ctx.setAlpha(CGFloat(1 - z))
        cv.ctx.translateBy(x: 0, y: CGFloat(z) * 300)
        drawCoderFromBehind(cv, distracted: distracted, typing: !inZoom && (t < T.bounceStart + 0.2 || distracted < 0.1))
        cv.fill(CGRect(x: 0, y: 1040, width: W, height: 40), C.ink)   // 桌面
        cv.ctx.restoreGState()
    }

    // 标题
    if t < T.zoomScene {
        caption(cv, copy.caption1, appear: prog(t, 0.05, 0.35))
    } else if t < T.camIn {
        caption(cv, copy.caption2, appear: prog(t, T.zoomScene + 0.05, T.zoomScene + 0.35))
    } else if t >= T.camOut + 0.15 {
        caption(cv, copy.caption3, appear: prog(t, T.camOut + 0.15, T.camOut + 0.45), color: C.indigo)
    }
    // 场景切换：色块擦除
    let wipe = prog(t, T.zoomScene - 0.18, T.zoomScene + 0.18)
    if wipe > 0 && wipe < 1 {
        let x = CGFloat(easeInOut(wipe)) * (W + 400) - 200
        cv.fill(CGRect(x: x - 600, y: 0, width: 600, height: H), C.indigo)
    }
}

// MARK: - 结尾：图标跳起，被四根钩绳拉回地面，挣扎，左移，出现名字

func drawEnd(_ cv: Canvas) {
    let t = cv.t - T.endCard
    cv.fill(CGRect(x: 0, y: 0, width: W, height: H), C.paper)
    let size: CGFloat = 280
    let ground: CGFloat = 720
    let visible = size * 0.85          // 图标可见方块；跳动高度按它算，和 Dock 一致
    // 图标整体（连同绳子、地面）左移
    let slide = easeInOut(prog(t, 1.85, 2.4))
    let cx = lerp(W / 2, W / 2 - 400, slide)

    // 1. 按 Dock 节奏跳一下；快到顶时四根钩绳射出钩住，把它拉回地面
    let jumpStart = 0.2
    let ropeFire = jumpStart + profile.first.d * 0.5 * 0.75
    let ropeHit = ropeFire + 0.13
    let pullEnd = ropeHit + 0.2
    var lift: CGFloat
    var rot: CGFloat = 0
    var squash: CGFloat = 0
    if t < ropeHit {
        lift = CGFloat(bounceHeight(t - jumpStart)) * visible
    } else if t < pullEnd {
        let h0 = CGFloat(bounceHeight(ropeHit - jumpStart)) * visible
        lift = h0 * CGFloat(1 - pow(prog(t, ropeHit, pullEnd), 2))   // 越拉越快
    } else {
        // 落地压扁一下，然后挣扎：往上挣、左右扭，越来越弱
        let s = t - pullEnd
        squash = CGFloat(max(0, 1 - s / 0.12)) * 0.08
        let env = s < 1.1 ? sin(s / 1.1 * .pi) * (1 - s / 1.6) : 0
        lift = CGFloat(max(0, sin(s * 24)) * 18 * env)
        rot = CGFloat(sin(s * 17) * 5 * env)
    }

    // 图标的可见方块（PNG 四周有透明边）
    let box = CGRect(x: cx - size / 2, y: ground - size - lift, width: size, height: size)
    let inset = size * 0.075
    var body = box.insetBy(dx: inset, dy: inset).offsetBy(dx: 0, dy: size * 0.012)
    body = CGRect(x: body.minX - body.width * squash / 2, y: body.minY + body.height * squash,
                  width: body.width * (1 + squash), height: body.height * (1 - squash))

    // 地面：只在图标下方一段
    cv.marker([CGPoint(x: cx - 245, y: ground + 4), CGPoint(x: cx + 245, y: ground + 4)], width: 12,
              color: C.ink.copy(alpha: 0.55)!, seed: 50, jitter: 1)

    // 钩子位置（随旋转一起转）
    func rotated(_ p: CGPoint) -> CGPoint {
        let o = CGPoint(x: body.midX, y: body.maxY), a = rot * .pi / 180
        let dx = p.x - o.x, dy = p.y - o.y
        return CGPoint(x: o.x + dx * cos(a) - dy * sin(a), y: o.y + dx * sin(a) + dy * cos(a))
    }
    // 两根钩住上沿两角，两根钩住左右两侧
    let hooks: [(CGPoint, CGFloat, Bool)] = [
        (CGPoint(x: body.minX + 40, y: body.minY), -1, true), (CGPoint(x: body.maxX - 40, y: body.minY), 1, true),
        (CGPoint(x: body.minX, y: body.midY + 30), -1, false), (CGPoint(x: body.maxX, y: body.midY + 30), 1, false),
    ]
    let anchors: [CGFloat] = [-215, 215, -152, 152]
    let fire = prog(t, ropeFire, ropeHit)

    func drawRopes() {
        guard fire > 0 else { return }
        for i in 0..<4 {
            let a = CGPoint(x: cx + anchors[i], y: ground + 2)
            let h = rotated(hooks[i].0)
            let f = CGFloat(easeOut(fire))
            let end = CGPoint(x: a.x + (h.x - a.x) * f, y: a.y + (h.y - a.y) * f)
            // 上沿的两根绳从图标背后绕过来：先到侧边再上去
            var pts = [a]
            if hooks[i].2 && f >= 1 {
                let side = CGPoint(x: hooks[i].1 < 0 ? body.minX - 6 : body.maxX + 6, y: body.minY + 30)
                pts.append(rotated(side))
            }
            pts.append(end)
            cv.marker(pts, width: 10, color: C.rope, seed: 60 + i, jitter: 0.8)
            cv.marker([CGPoint(x: a.x - 18, y: a.y + 2), CGPoint(x: a.x + 18, y: a.y + 2)], width: 13, color: C.ink, seed: 70 + i, jitter: 0.6)
        }
    }

    drawRopes()

    // 图标
    cv.ctx.saveGState()
    cv.ctx.translateBy(x: body.midX, y: body.maxY)
    cv.ctx.rotate(by: rot * .pi / 180)
    cv.ctx.scaleBy(x: 1 + squash, y: 1 - squash)
    cv.ctx.translateBy(x: -body.midX, y: -body.maxY)
    cv.ctx.setShadow(offset: CGSize(width: 0, height: 16), blur: 28, color: rgb(0x26215C, 0.22))
    cv.image(appIcon, in: box)
    cv.ctx.restoreGState()

    // 钩头压在图标边缘上
    if fire >= 1 {
        for (i, (p0, s, top)) in hooks.enumerated() {
            let p = rotated(p0)
            let pts: [CGPoint] = top
                ? [CGPoint(x: p.x, y: p.y - 4), CGPoint(x: p.x, y: p.y - 16), CGPoint(x: p.x - 16 * s, y: p.y - 16), CGPoint(x: p.x - 22 * s, y: p.y + 8)]
                : [CGPoint(x: p.x + 4 * s, y: p.y), CGPoint(x: p.x + 16 * s, y: p.y), CGPoint(x: p.x + 16 * s, y: p.y - 18), CGPoint(x: p.x - 8 * s, y: p.y - 24)]
            cv.marker(pts, width: 9, color: C.ink, seed: 80 + i, jitter: 0.4)
        }
    }

    // 名字和一句话
    let nameA = easeOut(prog(t, 2.15, 2.65))
    let tx = cx + 290
    if nameA > 0 {
        cv.ctx.saveGState(); cv.ctx.setAlpha(CGFloat(nameA))
        let x = tx + CGFloat(1 - nameA) * 40
        cv.text("No Bounce", size: 156, weight: .heavy, color: C.ink, at: CGPoint(x: x, y: ground - 120), tracking: -3)
        cv.text(copy.tagline, size: 40, weight: .semibold, color: rgb(0x5F5E5A),
                at: CGPoint(x: x + 6, y: ground - 40))
        cv.ctx.restoreGState()
    }
    // GitHub 链接：地面下方居中
    let urlA = easeOut(prog(t, 2.55, 3.0))
    if urlA > 0 {
        cv.ctx.saveGState(); cv.ctx.setAlpha(CGFloat(urlA))
        let s = copy.chip
        let w = cv.textWidth(s, size: 34, weight: .bold) + 48
        let r = CGRect(x: W / 2 - w / 2, y: ground + 110 + CGFloat(1 - urlA) * 20, width: w, height: 70)
        cv.fill(r, C.indigo, radius: 20)
        cv.text(s, size: 34, weight: .bold, color: C.white, at: CGPoint(x: r.minX + 24, y: r.midY + 12))
        cv.ctx.restoreGState()
    }
}

/// 底部字幕：半透明黑底白字，居中。
func subtitle(_ cv: Canvas) {
    guard showSubs else { return }
    for (start, end, line) in copy.subs where cv.t >= start && cv.t < end {
        let a = min(prog(cv.t, start, start + 0.15), 1 - prog(cv.t, end - 0.15, end))
        let size: CGFloat = 40
        let w = cv.textWidth(line, size: size, weight: .semibold) + 60
        let r = CGRect(x: W / 2 - w / 2, y: 962, width: w, height: 72)
        cv.ctx.saveGState(); cv.ctx.setAlpha(CGFloat(a))
        cv.fill(r, rgb(0x000000, 0.74), radius: 16)
        cv.text(line, size: size, weight: .semibold, color: C.white, at: CGPoint(x: W / 2, y: r.midY + 14), align: 0.5)
        cv.ctx.restoreGState()
    }
}

func render(_ cv: Canvas) {
    if cv.t >= T.endCard {
        drawEnd(cv)
        // 从主画面切入：白色块快速盖过
        let k = prog(cv.t, T.endCard, T.endCard + 0.2)
        if k < 1 { cv.fill(CGRect(x: 0, y: CGFloat(easeOut(k)) * H, width: W, height: H), C.indigo) }
    } else {
        drawMain(cv)
        subtitle(cv)
        let k = prog(cv.t, T.endCard - 0.2, T.endCard)
        if k > 0 { cv.fill(CGRect(x: 0, y: H - CGFloat(easeInOut(k)) * H, width: W, height: H), C.indigo) }
    }
}

// MARK: - 输出

func makeContext(_ w: Int, _ h: Int, data: UnsafeMutableRawPointer? = nil, bytesPerRow: Int = 0) -> CGContext {
    let ctx = CGContext(data: data, width: w, height: h, bitsPerComponent: 8, bytesPerRow: bytesPerRow,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
    // y 轴朝下，方便按屏幕坐标画
    ctx.translateBy(x: 0, y: CGFloat(h)); ctx.scaleBy(x: CGFloat(w) / W, y: -CGFloat(h) / H)
    ctx.interpolationQuality = .high
    return ctx
}

func savePNG(_ t: Double, _ name: String) {
    let ctx = makeContext(Int(W), Int(H))
    let cv = Canvas(ctx); cv.t = t; render(cv)
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: outDir.appendingPathComponent(name))
    print("wrote", name)
}

func writeMP4() {
    let url = outDir.appendingPathComponent("no-bounce-promo\(copy.suffix).mp4")
    try? FileManager.default.removeItem(at: url)
    let writer = try! AVAssetWriter(outputURL: url, fileType: .mp4)
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: Int(W), AVVideoHeightKey: Int(H),
        AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 12_000_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                                          AVVideoExpectedSourceFrameRateKey: FPS, AVVideoMaxKeyFrameIntervalKey: FPS],
    ])
    input.expectsMediaDataInRealTime = false
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: Int(W),
        kCVPixelBufferHeightKey as String: Int(H),
    ])
    writer.add(input)
    writer.startWriting(); writer.startSession(atSourceTime: .zero)
    let frames = Int(DURATION * Double(FPS))
    for f in 0..<frames {
        while !input.isReadyForMoreMediaData { usleep(1000) }
        var pb: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
        let buf = pb!
        CVPixelBufferLockBaseAddress(buf, [])
        let ctx = makeContext(Int(W), Int(H), data: CVPixelBufferGetBaseAddress(buf), bytesPerRow: CVPixelBufferGetBytesPerRow(buf))
        let cv = Canvas(ctx); cv.t = Double(f) / Double(FPS); render(cv)
        CVPixelBufferUnlockBaseAddress(buf, [])
        adaptor.append(buf, withPresentationTime: CMTime(value: CMTimeValue(f), timescale: CMTimeScale(FPS)))
        if f % 120 == 0 { print("frame \(f)/\(frames)") }
    }
    input.markAsFinished()
    let sem = DispatchSemaphore(value: 0)
    writer.finishWriting { sem.signal() }
    sem.wait()
    print("wrote", url.path, writer.status == .completed ? "ok" : "FAILED \(String(describing: writer.error))")
}

/// README 用的 GIF：缩小、降帧。
func writeGIF(width: Int = 800, fps: Int = 20) {
    let url = outDir.appendingPathComponent("no-bounce-demo\(copy.suffix).gif")
    let h = Int(Double(width) * Double(H / W))
    let frames = Int(DURATION * Double(fps))
    showSubs = false
    defer { showSubs = true }
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, frames, nil)!
    CGImageDestinationSetProperties(dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
    let props = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 1.0 / Double(fps),
                                                 kCGImagePropertyGIFUnclampedDelayTime: 1.0 / Double(fps)]] as CFDictionary
    for f in 0..<frames {
        let ctx = makeContext(width, h)
        let cv = Canvas(ctx); cv.t = Double(f) / Double(fps); render(cv)
        CGImageDestinationAddImage(dest, ctx.makeImage()!, props)
    }
    CGImageDestinationFinalize(dest)
    print("wrote", url.path)
}

try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
let args = Array(CommandLine.arguments.dropFirst(2)).filter { !$0.hasPrefix("lang=") }
if args.first == "frame" {
    for s in args.dropFirst() { if let t = Double(s) { savePNG(t, "frame-\(s).png") } }
} else {
    writeMP4()
    if !args.contains("nogif") { writeGIF() }
}
