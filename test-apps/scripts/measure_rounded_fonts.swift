// Prints widths of interface strings in the rounded system font as JSON. Run by scripts/measure_rounded_fonts.sh in a simulator.
// Arguments: iOS version, file with one string per line. Each row's widths are in the order of the strings in that file.
import UIKit

let ios = CommandLine.arguments[1]
let texts = try! String(contentsOfFile: CommandLine.arguments[2], encoding: .utf8).split(separator: "\n").map(String.init)
let weights: [(String, UIFont.Weight)] = [("regular", .regular), ("medium", .medium), ("semibold", .semibold), ("bold", .bold), ("heavy", .heavy)]
var rows: [String] = []
for size in [11, 13, 15, 17, 20, 24, 28, 34] {
    for (name, weight) in weights {
        let descriptor = UIFont.systemFont(ofSize: CGFloat(size), weight: weight).fontDescriptor.withDesign(.rounded)!
        let font = UIFont(descriptor: descriptor, size: CGFloat(size))
        let widths = texts.map { String(format: "%.4f", NSAttributedString(string: $0, attributes: [.font: font]).size().width) }
        rows.append("{\"ios\": \"\(ios)\", \"design\": \"rounded\", \"size\": \(size), \"weight\": \"\(name)\", \"widths\": [\(widths.joined(separator: ", "))]}")
    }
}
print("[\n" + rows.joined(separator: ",\n") + "\n]")
