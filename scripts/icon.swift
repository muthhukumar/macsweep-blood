// Draws assets/AppIcon.icns: a printed-dot drop of blood on near-black. Run: swift scripts/icon.swift
import AppKit
let bayer: [Double] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
let dir = "build/AppIcon.iconset"
try! FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
func draw(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let c = NSGraphicsContext(bitmapImageRep: rep)!; NSGraphicsContext.current = c
    let s = Double(px), g = c.cgContext
    g.addPath(CGPath(roundedRect: CGRect(x: s * 0.1, y: s * 0.1, width: s * 0.8, height: s * 0.8), cornerWidth: s * 0.18, cornerHeight: s * 0.18, transform: nil))
    g.setFillColor(CGColor(red: 0.055, green: 0.05, blue: 0.05, alpha: 1)); g.fillPath()
    let drop = CGMutablePath(), x = s / 2, r = s * 0.21, cy = s * 0.40
    drop.move(to: CGPoint(x: x, y: s * 0.80))
    drop.addCurve(to: CGPoint(x: x - r, y: cy), control1: CGPoint(x: x - s * 0.05, y: s * 0.68), control2: CGPoint(x: x - r, y: s * 0.52))
    drop.addArc(center: CGPoint(x: x, y: cy), radius: r, startAngle: .pi, endAngle: 0, clockwise: false)
    drop.addCurve(to: CGPoint(x: x, y: s * 0.80), control1: CGPoint(x: x + r, y: s * 0.52), control2: CGPoint(x: x + s * 0.05, y: s * 0.68))
    g.addPath(drop); g.clip()
    g.setFillColor(CGColor(red: 0.863, green: 0.122, blue: 0.227, alpha: 1)); g.fill(CGRect(x: 0, y: 0, width: s, height: s))
    if px >= 64 {
        let n = 96, d = s / Double(n)
        for j in 0..<n { for i in 0..<n {
            let u = (Double(i) + 0.5) / Double(n), v = (Double(j) + 0.5) / Double(n)
            let shade = max(0, (u - 0.46) * 2.1 + (0.42 - v) * 1.5)
            if shade > (bayer[(j % 4) * 4 + i % 4] + 0.5) / 16 { g.setFillColor(CGColor(red: 0.27, green: 0.05, blue: 0.1, alpha: 1)); g.fill(CGRect(x: Double(i) * d, y: Double(j) * d, width: d, height: d)) }
            let hx = (u - 0.42) / 0.035, hy = (v - 0.45) / 0.075
            if hx * hx + hy * hy < 1 { g.setFillColor(CGColor(red: 1, green: 0.95, blue: 0.93, alpha: 1)); g.fill(CGRect(x: Double(i) * d, y: Double(j) * d, width: d, height: d)) }
        } }
    }
    return rep.representation(using: .png, properties: [:])!
}
for (name, px) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128), ("128x128@2x", 256), ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
    try! draw(px).write(to: URL(fileURLWithPath: "\(dir)/icon_\(name).png"))
}
let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil"); p.arguments = ["-c", "icns", dir, "-o", "assets/AppIcon.icns"]; try! p.run(); p.waitUntilExit()
