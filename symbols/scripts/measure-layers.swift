// Records how Apple's symbols use colour layers and variable values: numbers only, never shapes or pictures.
// Runs in the iOS Simulator on a Mac, like measure.swift.
//
//   xcrun -sdk iphonesimulator swiftc -target arm64-apple-ios17.0-simulator scripts/measure-layers.swift -o /tmp/layers
//   xcrun simctl spawn booted /tmp/layers /tmp/names.txt > layers.json
//
// palette       share of the ink in the first, second and third palette colour
// hierarchical  the opacities used, darkest first
// steps         the variable values at which the image changes, going up from 0
// dim           the opacity of the parts that are off at value 0
import UIKit

let base = UIImage.SymbolConfiguration(pointSize: 60, weight: .regular)

/// The pixels as premultiplied RGBA.
func pixels(_ image: UIImage) -> [UInt8] {
    let width = Int(image.size.width.rounded(.up)) + 4, height = Int(image.size.height.rounded(.up)) + 4
    var data = [UInt8](repeating: 0, count: width * height * 4)
    data.withUnsafeMutableBytes { bytes in
        let context = CGContext(data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        UIGraphicsPushContext(context)
        image.draw(at: CGPoint(x: 2, y: 2))
        UIGraphicsPopContext()
    }
    return data
}

func alphas(_ data: [UInt8]) -> [Int] { stride(from: 3, to: data.count, by: 4).map { Int(data[$0]) } }

/// The opacities of even areas, darkest first. Edges have few pixels of any one value.
func levels(_ data: [UInt8]) -> [Double] {
    var count = [Int](repeating: 0, count: 256)
    for a in alphas(data) where a > 0 { count[a] += 1 }
    let total = max(1, count.reduce(0, +))
    return (1...255).reversed().filter { count[$0] * 25 > total }.map { (Double($0) / 255 * 1000).rounded() / 1000 }
}

var result: [String: [String: Any]] = [:]
for name in try! String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8).split(separator: "\n").map(String.init) {
    autoreleasepool {
        var entry: [String: Any] = [:]
        let palette = base.applying(UIImage.SymbolConfiguration(paletteColors: [.init(red: 1, green: 0, blue: 0, alpha: 1), .init(red: 0, green: 1, blue: 0, alpha: 1), .init(red: 0, green: 0, blue: 1, alpha: 1)]))
        guard let image = UIImage(systemName: name, withConfiguration: palette) else { return }
        let data = pixels(image)
        var sums = [0, 0, 0]
        for i in stride(from: 0, to: data.count, by: 4) { for c in 0..<3 { sums[c] += Int(data[i + c]) } }
        let all = Double(max(1, sums.reduce(0, +)))
        entry["palette"] = sums.map { (Double($0) / all * 1000).rounded() / 1000 }
        if let image = UIImage(systemName: name, withConfiguration: base.applying(UIImage.SymbolConfiguration(hierarchicalColor: .black))) {
            entry["hierarchical"] = levels(pixels(image))
        }
        func at(_ value: Double) -> [UInt8]? {
            UIImage(systemName: name, variableValue: value, configuration: base).map { pixels($0.withTintColor(.black, renderingMode: .alwaysOriginal)) }
        }
        if let none = at(0), let full = at(1), none != full {
            var steps: [Double] = [], previous = none
            for i in 1...100 {
                guard let now = at(Double(i) / 100) else { break }
                if now != previous { steps.append(Double(i) / 100) }
                previous = now
            }
            entry["steps"] = steps
            entry["dim"] = levels(none)
        }
        result[name] = entry
    }
}
let json = try! JSONSerialization.data(withJSONObject: ["ios": UIDevice.current.systemVersion, "symbols": result], options: [.sortedKeys, .prettyPrinted])
print(String(decoding: json, as: UTF8.self))
