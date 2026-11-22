// Draws the Hearth app icon into an .iconset folder.
// Usage: swift Tools/make_icon.swift build/Hearth.iconset
import AppKit

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Hearth.iconset"
try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)

func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

func draw(_ px: Int) -> Data? {
    let s = CGFloat(px)
    guard let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                              space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    // macOS icon grid: 824/1024 body with shadow room.
    let inset = s * 0.098
    let body = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let radius = body.width * 0.225
    let shape = CGPath(roundedRect: body, cornerWidth: radius, cornerHeight: radius, transform: nil)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.012), blur: s * 0.03, color: color(0x000000, 0.28))
    ctx.addPath(shape); ctx.setFillColor(color(0x6B7A66)); ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(shape); ctx.clip()
    let grad = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [color(0x7D8C77), color(0x56644F)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: body.maxY), end: CGPoint(x: 0, y: body.minY), options: [])
    // Warm glow behind the hearth
    let glow = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [color(0xF2C66B, 0.55), color(0xF2C66B, 0)] as CFArray, locations: [0, 1])!
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: s / 2, y: s * 0.38), startRadius: 0, endCenter: CGPoint(x: s / 2, y: s * 0.38), endRadius: s * 0.42, options: [])
    ctx.restoreGState()

    // Mark: arch + flame (y up in CG, so flip the design)
    let m = CGRect(x: s * 0.29, y: s * 0.25, width: s * 0.42, height: s * 0.48)
    let w = m.width, h = m.height
    let archCenterY = m.maxY - h * 0.45
    let ring = CGMutablePath()
    ring.move(to: CGPoint(x: m.minX, y: m.minY))
    ring.addLine(to: CGPoint(x: m.minX, y: archCenterY))
    ring.addArc(center: CGPoint(x: m.midX, y: archCenterY), radius: w / 2, startAngle: .pi, endAngle: 0, clockwise: true)
    ring.addLine(to: CGPoint(x: m.maxX, y: m.minY))
    let t = w * 0.15
    ring.addLine(to: CGPoint(x: m.maxX - t, y: m.minY))
    ring.addLine(to: CGPoint(x: m.maxX - t, y: archCenterY))
    ring.addArc(center: CGPoint(x: m.midX, y: archCenterY), radius: w / 2 - t, startAngle: 0, endAngle: .pi, clockwise: false)
    ring.addLine(to: CGPoint(x: m.minX + t, y: m.minY))
    ring.closeSubpath()
    ctx.addPath(ring); ctx.setFillColor(color(0xFBF6EA)); ctx.fillPath()

    // Hearth floor
    ctx.setFillColor(color(0xFBF6EA))
    ctx.fill(CGRect(x: m.minX - w * 0.1, y: m.minY - h * 0.07, width: w * 1.2, height: h * 0.07))

    let fx = m.midX, fb = m.minY + h * 0.05, ft = m.maxY - h * 0.36
    let flame = CGMutablePath()
    flame.move(to: CGPoint(x: fx, y: ft))
    flame.addCurve(to: CGPoint(x: fx, y: fb), control1: CGPoint(x: fx + w * 0.3, y: ft - h * 0.2), control2: CGPoint(x: fx + w * 0.24, y: fb))
    flame.addCurve(to: CGPoint(x: fx, y: ft), control1: CGPoint(x: fx - w * 0.24, y: fb), control2: CGPoint(x: fx - w * 0.17, y: ft - h * 0.24))
    ctx.saveGState()
    ctx.addPath(flame); ctx.clip()
    let fgrad = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [color(0xF6D27A), color(0xE08A3C)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(fgrad, start: CGPoint(x: 0, y: ft), end: CGPoint(x: 0, y: fb), options: [])
    ctx.restoreGState()

    guard let img = ctx.makeImage() else { return nil }
    return NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])
}

for (name, px) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128),
                   ("128x128@2x", 256), ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
    if let d = draw(px) { try? d.write(to: URL(fileURLWithPath: "\(out)/icon_\(name).png")) }
}
print("Icon written to \(out)")
