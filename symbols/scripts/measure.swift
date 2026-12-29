// Records the size and baseline of Apple's symbol images, never their shapes. Runs in the iOS Simulator on a Mac.
//
//   xcrun -sdk iphonesimulator swiftc -target arm64-apple-ios17.0-simulator scripts/measure.swift -o /tmp/measure
//   cut -f1 data/icons.tsv | tail -n +2 | grep -v '^=' > /tmp/names.txt
//   xcrun simctl spawn booted /tmp/measure /tmp/names.txt > data/measurements.json
import UIKit

func measure(_ name: String, _ size: CGFloat, _ weight: UIImage.SymbolWeight, _ scale: UIImage.SymbolScale) -> [Double]? {
    let configuration = UIImage.SymbolConfiguration(pointSize: size, weight: weight, scale: scale)
    guard let image = UIImage(systemName: name, withConfiguration: configuration) else { return nil }
    return [image.size.width, image.size.height, image.baselineOffsetFromBottom ?? 0].map(Double.init)
}

let names = try! String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8).split(separator: "\n").map(String.init)
var symbols: [String: [Double]] = [:], missing: [String] = [], scaling: [[String: Any]] = []
for name in names {
    if let m = measure(name, 100, .regular, .medium) { symbols[name] = m } else { missing.append(name) }
}
// How size follows weight, scale and point size, for a few shapes.
for name in ["circle", "circle.fill", "star.circle", "plus.square", "plus", "chevron.right", "heart", "person.fill", "square.and.arrow.up"] {
    for size in [12.0, 17, 24, 100] {
        for weight in 1...9 {
            for scale in 1...3 where size == 17 || (weight == 4 && scale == 2) {
                if let m = measure(name, size, UIImage.SymbolWeight(rawValue: weight)!, UIImage.SymbolScale(rawValue: scale)!) {
                    scaling.append(["name": name, "size": size, "weight": weight, "scale": scale, "measured": m])
                }
            }
        }
    }
}
let result: [String: Any] = ["ios": UIDevice.current.systemVersion, "symbols": symbols, "missing": missing, "scaling": scaling]
let data = try! JSONSerialization.data(withJSONObject: result, options: [.sortedKeys, .prettyPrinted])
FileHandle.standardOutput.write(data)
