// Prints NSAttributedString widths of interface strings as JSON lines. Run by scripts/measure_interface_fonts.sh in a simulator.
// Arguments: iOS version, file with one string per line.
import UIKit

let ios = CommandLine.arguments[1]
let texts = try! String(contentsOfFile: CommandLine.arguments[2], encoding: .utf8).split(separator: "\n").map(String.init)
let weights: [(String, UIFont.Weight)] = [("regular", .regular), ("medium", .medium), ("semibold", .semibold), ("bold", .bold)]
var rows: [String] = []

func measure(_ texts: [String], sizes: [Int], extra: String, font: (CGFloat, UIFont.Weight) -> UIFont) {
    for size in sizes {
        for (name, weight) in weights {
            for text in texts {
                let width = NSAttributedString(string: text, attributes: [.font: font(CGFloat(size), weight)]).size().width
                let quoted = String(decoding: try! JSONEncoder().encode(text), as: UTF8.self)
                rows.append("{\"ios\": \"\(ios)\", \"size\": \(size), \"weight\": \"\(name)\", \"text\": \(quoted), \"width\": \(width)\(extra)}")
            }
        }
    }
}
measure(texts, sizes: [12, 15, 17, 20, 28, 34], extra: "") { .systemFont(ofSize: $0, weight: $1) }
measure(["0", "1", "12:34", "0123456789"], sizes: [12, 15, 17, 20, 28, 34, 48], extra: ", \"design\": \"monospacedDigit\"") {
    .monospacedDigitSystemFont(ofSize: $0, weight: $1)
}
print("[\n" + rows.joined(separator: ",\n") + "\n]")
