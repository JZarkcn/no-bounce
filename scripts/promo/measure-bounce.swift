// 从 Dock 跳动录屏里量出跳动节奏，写成 make-promo 用的 bounce.json。
// Dock 在屏幕左边（录屏机器的设置）。
// 用法：swiftc -O scripts/promo/measure-bounce.swift -o build/promo/measure && build/promo/measure <bounce.mov> <输出目录> [frames]
//   frames：只导出几张底部截图（看 Dock 在哪），不做测量。
// 做法：逐帧取屏幕底部一条，找随时间变化最大的那几列（跳动的图标），
//       对每帧算这几列里“和第一帧不同”的最高一行，得到图标顶边高度随时间的曲线。
import AVFoundation
import AppKit

let args = CommandLine.arguments
let movURL = URL(fileURLWithPath: args[1])
let outDir = URL(fileURLWithPath: args.count > 2 ? args[2] : ".")
let framesOnly = args.contains("frames")

let asset = AVURLAsset(url: movURL)
let track = asset.tracks(withMediaType: .video)[0]
let reader = try! AVAssetReader(asset: asset)
let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
])
reader.add(output)
reader.startReading()

var times: [Double] = []
var strips: [[UInt8]] = []          // 每帧底部条带的灰度
var stripW = 0, stripH = 0, stripY0 = 0
var fullH = 0

var n = 0
while let sb = output.copyNextSampleBuffer() {
    guard let pb = CMSampleBufferGetImageBuffer(sb) else { continue }
    let t = CMSampleBufferGetPresentationTimeStamp(sb).seconds
    CVPixelBufferLockBaseAddress(pb, .readOnly)
    let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb)
    let bpr = CVPixelBufferGetBytesPerRow(pb)
    let base = CVPixelBufferGetBaseAddress(pb)!.assumingMemoryBound(to: UInt8.self)
    // Dock 在左边：取屏幕最左一条（宽 depth 像素）。把它转成“远离屏幕边 = 行号小”的条带，
    // 这样跳动（往右）和底部 Dock 的跳动（往上）用同一套算法。
    let depth = 260
    if stripW == 0 { stripW = h; fullH = h; stripH = depth; stripY0 = 0 }
    if framesOnly {
        if n % 30 == 0 {
            let ctx = CGContext(data: nil, width: depth, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
            let dst = ctx.data!.assumingMemoryBound(to: UInt8.self)
            for y in 0..<h { memcpy(dst + y * ctx.bytesPerRow, base + y * bpr, depth * 4) }
            let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
            try! rep.representation(using: .png, properties: [:])!.write(to: outDir.appendingPathComponent(String(format: "rec-%04d.png", n)))
        }
    } else {
        // g[d * h + r]：d = 0 是离屏幕边最远的一列，r = 沿 Dock 方向的行
        var g = [UInt8](repeating: 0, count: h * depth)
        for r in 0..<h {
            let row = base + r * bpr
            for x in 0..<depth {
                let p = row + x * 4
                g[(depth - 1 - x) * h + r] = UInt8((Int(p[0]) + Int(p[1]) * 2 + Int(p[2])) / 4)
            }
        }
        strips.append(g)
        times.append(t)
    }
    CVPixelBufferUnlockBaseAddress(pb, .readOnly)
    n += 1
}
print("frames:", n, "size:", stripW, "x", fullH)
if framesOnly { exit(0) }

// 1. 每列的时间方差，找跳动图标的列
let w = stripW, hS = stripH
var colVar = [Double](repeating: 0, count: w)
for x in stride(from: 0, to: w, by: 1) {
    var acc = 0.0
    for y in stride(from: 0, to: hS, by: 4) {
        var mean = 0.0
        for s in strips { mean += Double(s[y * w + x]) }
        mean /= Double(strips.count)
        var v = 0.0
        for s in strips { let d = Double(s[y * w + x]) - mean; v += d * d }
        acc += v
    }
    colVar[x] = acc
}
// 可用环境变量限定沿 Dock 方向的范围（录屏里别的窗口内容也在变）
let env = ProcessInfo.processInfo.environment
let r0 = Int(env["R0"] ?? "") ?? 0, r1 = Int(env["R1"] ?? "") ?? (w - 1)
let maxVar = colVar[r0...r1].max()!
let hot = (r0...r1).filter { colVar[$0] > maxVar * 0.35 }
let x0 = hot.min()!, x1 = hot.max()!
print("bouncing columns:", x0, "...", x1)

// 2. 静止参考：各行在这几列的“最常见”灰度（中位数）——大部分时间里没被图标盖住的背景，
//    再找每帧最高的“明显不同于背景”的行 = 图标顶边。
var top = [Int](repeating: hS, count: strips.count)
// 用时间中位数做背景（图标在空中/地上各占一部分时间，中位数接近“没图标”的背景只在高处成立）
var bg = [UInt8](repeating: 0, count: w * hS)
for y in 0..<hS {
    for x in x0...x1 {
        var vals = strips.map { $0[y * w + x] }
        vals.sort()
        bg[y * w + x] = vals[vals.count / 2]
    }
}
for (i, s) in strips.enumerated() {
    for y in 0..<hS {
        var diff = 0
        for x in x0...x1 where abs(Int(s[y * w + x]) - Int(bg[y * w + x])) > 40 { diff += 1 }
        if diff > (x1 - x0) / 6 { top[i] = y; break }
    }
}
// 输出曲线
var csv = "t,top\n"
for i in 0..<times.count { csv += String(format: "%.4f,%d\n", times[i], top[i]) }
try! csv.write(to: outDir.appendingPathComponent("bounce-curve.csv"), atomically: true, encoding: .utf8)
print("wrote bounce-curve.csv; icon width ~", x1 - x0, "px")
