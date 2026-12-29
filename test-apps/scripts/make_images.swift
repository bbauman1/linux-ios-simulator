// Draws the asset catalog images used by the test apps. Run on a Mac: swift scripts/make_images.swift
import CoreGraphics
import Foundation
import ImageIO

func write(_ name: String, to catalog: String, width: Int, height: Int, draw: (CGContext, CGFloat, CGFloat) -> Void) throws {
    let dir = URL(fileURLWithPath: "\(catalog)/\(name).imageset")
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    var entries: [String] = []
    for scale in 1...3 {
        let ctx = CGContext(data: nil, width: width * scale, height: height * scale, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.translateBy(x: 0, y: CGFloat(height * scale))
        ctx.scaleBy(x: CGFloat(scale), y: -CGFloat(scale))
        draw(ctx, CGFloat(width), CGFloat(height))
        let file = scale == 1 ? "\(name).png" : "\(name)@\(scale)x.png"
        let dest = CGImageDestinationCreateWithURL(dir.appendingPathComponent(file) as CFURL, "public.png" as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
        CGImageDestinationFinalize(dest)
        entries.append("    { \"filename\" : \"\(file)\", \"idiom\" : \"universal\", \"scale\" : \"\(scale)x\" }")
    }
    let info = "  \"info\" : { \"author\" : \"xcode\", \"version\" : 1 }"
    try "{\n  \"images\" : [\n\(entries.joined(separator: ",\n"))\n  ],\n\(info)\n}\n"
        .write(to: dir.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
    try "{\n\(info)\n}\n".write(toFile: "\(catalog)/Contents.json", atomically: true, encoding: .utf8)
}

func color(_ hex: Int) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}

for app in ["02-canvas-uikit", "02-canvas-swiftui"] {
    // Four coloured quadrants, a white disc and a one-point border: any flip, crop or stretch is easy to see.
    try write("Pattern", to: "\(app)/Sources/Assets.xcassets", width: 60, height: 40) { ctx, w, h in
        for (i, hex) in [0xE5484D, 0x30A46C, 0x3E63DD, 0xFFB224].enumerated() {
            ctx.setFillColor(color(hex))
            ctx.fill(CGRect(x: CGFloat(i % 2) * w / 2, y: CGFloat(i / 2) * h / 2, width: w / 2, height: h / 2))
        }
        ctx.setFillColor(color(0xFFFFFF)); ctx.fillEllipse(in: CGRect(x: 6, y: 5, width: 10, height: 10))
        ctx.setStrokeColor(color(0x000000)); ctx.stroke(CGRect(x: 0.5, y: 0.5, width: w - 1, height: h - 1), width: 1)
    }
}

let products: [(String, Int, Int)] = [
    ("mug", 0xF4D9C6, 0xC4572E), ("lamp", 0xFFF0C2, 0xE0A100), ("plant", 0xD8F0DF, 0x2B8A57), ("chair", 0xDCE4FB, 0x3E63DD),
    ("clock", 0xEADCF7, 0x7C4DC4), ("vase", 0xFBDDE3, 0xD0415F), ("book", 0xD9EEF2, 0x1B7F93), ("bowl", 0xE9E6DF, 0x6E6250),
]
for app in ["06-store-uikit", "06-store-swiftui"] {
    for (name, back, front) in products {
        try write(name, to: "\(app)/Sources/Assets.xcassets", width: 200, height: 200) { ctx, w, h in
            ctx.setFillColor(color(back)); ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
            ctx.setFillColor(color(front)); ctx.setStrokeColor(color(front)); ctx.setLineWidth(12); ctx.setLineCap(.round)
            switch name {
            case "mug":
                ctx.addPath(CGPath(roundedRect: CGRect(x: 55, y: 60, width: 75, height: 90), cornerWidth: 12, cornerHeight: 12, transform: nil)); ctx.fillPath()
                ctx.strokeEllipse(in: CGRect(x: 112, y: 80, width: 40, height: 45))
            case "lamp":
                ctx.addLines(between: [CGPoint(x: 80, y: 45), CGPoint(x: 120, y: 45), CGPoint(x: 145, y: 100), CGPoint(x: 55, y: 100)]); ctx.fillPath()
                ctx.strokeLineSegments(between: [CGPoint(x: 100, y: 100), CGPoint(x: 100, y: 155), CGPoint(x: 75, y: 157), CGPoint(x: 125, y: 157)])
            case "plant":
                ctx.addLines(between: [CGPoint(x: 70, y: 115), CGPoint(x: 130, y: 115), CGPoint(x: 120, y: 160), CGPoint(x: 80, y: 160)]); ctx.fillPath()
                for angle in [-0.6, 0, 0.6] {
                    ctx.saveGState(); ctx.translateBy(x: 100, y: 115); ctx.rotate(by: angle)
                    ctx.fillEllipse(in: CGRect(x: -13, y: -75, width: 26, height: 75)); ctx.restoreGState()
                }
            case "chair":
                ctx.addPath(CGPath(roundedRect: CGRect(x: 65, y: 40, width: 70, height: 65), cornerWidth: 14, cornerHeight: 14, transform: nil))
                ctx.addPath(CGPath(roundedRect: CGRect(x: 55, y: 112, width: 90, height: 16), cornerWidth: 8, cornerHeight: 8, transform: nil)); ctx.fillPath()
                ctx.strokeLineSegments(between: [CGPoint(x: 68, y: 128), CGPoint(x: 62, y: 160), CGPoint(x: 132, y: 128), CGPoint(x: 138, y: 160)])
            case "clock":
                ctx.strokeEllipse(in: CGRect(x: 50, y: 50, width: 100, height: 100))
                ctx.strokeLineSegments(between: [CGPoint(x: 100, y: 100), CGPoint(x: 100, y: 72), CGPoint(x: 100, y: 100), CGPoint(x: 120, y: 110)])
            case "vase":
                ctx.fill(CGRect(x: 85, y: 45, width: 30, height: 40)); ctx.fillEllipse(in: CGRect(x: 62, y: 70, width: 76, height: 90))
            case "book":
                ctx.fill(CGRect(x: 60, y: 45, width: 80, height: 110)); ctx.setFillColor(color(back))
                ctx.fill(CGRect(x: 72, y: 45, width: 5, height: 110)); ctx.fill(CGRect(x: 90, y: 65, width: 36, height: 8))
            default:
                ctx.addArc(center: CGPoint(x: 100, y: 90), radius: 55, startAngle: 0, endAngle: .pi, clockwise: false); ctx.fillPath()
                ctx.fill(CGRect(x: 78, y: 142, width: 44, height: 12))
            }
        }
    }
}
