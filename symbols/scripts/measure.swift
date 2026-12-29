// Records the size and baseline of Apple's symbol images, never their shapes. Runs in the iOS Simulator on a Mac.
//
//   xcrun -sdk iphonesimulator swiftc -target arm64-apple-ios17.0-simulator scripts/measure.swift -o /tmp/measure
//   cut -f1 data/icons.tsv | tail -n +2 | grep -v '^=' > /tmp/names.txt
//   xcrun simctl spawn booted /tmp/measure /tmp/names.txt > data/measurements.json
import SwiftUI
import UIKit

func measure(_ name: String, _ size: CGFloat, _ weight: UIImage.SymbolWeight, _ scale: UIImage.SymbolScale) -> [Double]? {
    let configuration = UIImage.SymbolConfiguration(pointSize: size, weight: weight, scale: scale)
    guard let image = UIImage(systemName: name, withConfiguration: configuration) else { return nil }
    let insets = image.alignmentRectInsets
    return [image.size.width, image.size.height, image.baselineOffsetFromBottom ?? 0,
            insets.top, insets.left, insets.bottom, insets.right].map { Double($0) }
}

/// Reports its only child's size and baseline. (A stack with one child never asks for the baseline.)
struct Probe: Layout {
    let report: ([Double]) -> Void
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let child = subviews[0].dimensions(in: .unspecified)
        report([Double(child.width), Double(child.height), Double(child[VerticalAlignment.firstTextBaseline])])
        return CGSize(width: child.width, height: child.height)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {}
}

/// The size SwiftUI gives Image(systemName:), and its baseline measured from the top. It differs from UIImage.size.
@MainActor func measureInSwiftUI(_ name: String, _ size: CGFloat, _ weight: Font.Weight, _ scale: Image.Scale) -> [Double] {
    var result: [Double] = []
    let probe = Probe { result = $0 }
    let image = Image(systemName: name).font(.system(size: size, weight: weight)).imageScale(scale)
    _ = UIHostingController(rootView: probe { image }).sizeThatFits(in: CGSize(width: 2000, height: 2000))
    return result
}

let names = try! String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8).split(separator: "\n").map(String.init)
var symbols: [String: [Double]] = [:], swiftUI: [String: [Double]] = [:], enclosed: [String] = [], missing: [String] = [], scaling: [[String: Any]] = []
for name in names {
    if let m = measure(name, 100, .regular, .medium) {
        symbols[name] = m
        swiftUI[name] = MainActor.assumeIsolated { measureInSwiftUI(name, 100, .regular, .medium) }
    } else { missing.append(name) }
}
// Which names exist inside a shape.
let letters = "abcdefghijklmnopqrstuvwxyz".map(String.init) + (0...50).map(String.init)
for name in names + letters {
    for shape in ["circle", "square", "rectangle", "rectangle.portrait", "app"] {
        for full in ["\(name).\(shape)", "\(name).\(shape).fill"] where UIImage(systemName: full) != nil { enclosed.append(full) }
    }
}
// How size follows weight, scale and point size, for a few shapes.
for name in ["circle", "circle.fill", "star.circle", "plus.square", "plus", "chevron.right", "heart", "person.fill", "square.and.arrow.up"] {
    for size in [12.0, 17, 24, 100] {
        for weight in 1...9 {
            for scale in 1...3 where size == 17 || (weight == 4 && scale == 2) {
                if let m = measure(name, size, UIImage.SymbolWeight(rawValue: weight)!, UIImage.SymbolScale(rawValue: scale)!) {
                    let fontWeight: [Font.Weight] = [.ultraLight, .thin, .light, .regular, .medium, .semibold, .bold, .heavy, .black]
                    let swiftUI = MainActor.assumeIsolated {
                        measureInSwiftUI(name, size, fontWeight[weight - 1], [.small, .medium, .large][scale - 1])
                    }
                    scaling.append(["name": name, "size": size, "weight": weight, "scale": scale, "measured": m, "swiftUI": swiftUI])
                }
            }
        }
    }
}
let result: [String: Any] = ["ios": UIDevice.current.systemVersion, "symbols": symbols, "swiftUI": swiftUI, "enclosed": enclosed, "missing": missing, "scaling": scaling]
let data = try! JSONSerialization.data(withJSONObject: result, options: [.sortedKeys, .prettyPrinted])
FileHandle.standardOutput.write(data)
