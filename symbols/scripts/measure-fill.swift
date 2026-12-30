// Records how a variable value fills the symbols that change at every hundredth: only how much is on, never shapes or pictures.
// Runs in the iOS Simulator on a Mac, like measure.swift.
//
//   xcrun -sdk iphonesimulator swiftc -target arm64-apple-ios17.0-simulator scripts/measure-fill.swift -o /tmp/fill
//   xcrun simctl spawn booted /tmp/fill /tmp/smooth.txt > fill.json
//
// around  24 directions from the middle, clockwise from the top: the opacity there relative to value 1, or -1 without ink
// up      12 bands from the bottom to the top, the same way
import UIKit

func alphas(_ name: String, _ value: Double) -> (width: Int, height: Int, data: [Double])? {
    let configuration = UIImage.SymbolConfiguration(pointSize: 100, weight: .regular)
    guard let image = UIImage(systemName: name, variableValue: value, configuration: configuration)?
        .withTintColor(.black, renderingMode: .alwaysOriginal) else { return nil }
    let width = Int(image.size.width.rounded(.up)), height = Int(image.size.height.rounded(.up))
    var data = [UInt8](repeating: 0, count: width * height * 4)
    data.withUnsafeMutableBytes { bytes in
        // UIKit draws with y going down, so the rows are turned over: row 0 is the top.
        let context = CGContext(data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)
        UIGraphicsPushContext(context)
        image.draw(in: CGRect(x: 0, y: 0, width: width, height: height))
        UIGraphicsPopContext()
    }
    return (width, height, stride(from: 3, to: data.count, by: 4).map { Double(data[$0]) / 255 })
}

var result: [String: Any] = [:]
for name in try! String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8).split(separator: "\n").map(String.init) {
    guard let full = alphas(name, 1) else { continue }
    var rows: [String: Any] = [:]
    for value in [0.0, 0.1, 0.25, 0.5, 0.75, 0.9] {
        guard let now = alphas(name, value), now.width == full.width, now.height == full.height else { continue }
        var around = [(Double, Double)](repeating: (0, 0), count: 24), up = [(Double, Double)](repeating: (0, 0), count: 12)
        for y in 0..<full.height {
            for x in 0..<full.width {
                let i = y * full.width + x
                let dx = Double(x) + 0.5 - Double(full.width) / 2, dy = Double(y) + 0.5 - Double(full.height) / 2
                var turn = atan2(dx, -dy) / (2 * .pi)
                if turn < 0 { turn += 1 }
                let a = min(23, Int(turn * 24)), b = 11 - min(11, y * 12 / full.height)
                around[a] = (around[a].0 + now.data[i], around[a].1 + full.data[i])
                up[b] = (up[b].0 + now.data[i], up[b].1 + full.data[i])
            }
        }
        let share = { (v: (Double, Double)) in v.1 < 1 ? -1 : (v.0 / v.1 * 100).rounded() / 100 }
        rows["\(value)"] = ["around": around.map(share), "up": up.map(share)]
    }
    result[name] = rows
}
let json = try! JSONSerialization.data(withJSONObject: ["ios": UIDevice.current.systemVersion, "symbols": result], options: [.sortedKeys])
print(String(decoding: json, as: UTF8.self))
