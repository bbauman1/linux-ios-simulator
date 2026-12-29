// Prints NSAttributedString widths for the system font as JSON lines. Run by scripts/measure_fonts.sh inside a simulator.
import UIKit

let texts = ["Hello, world", "The quick brown fox jumps over the lazy dog", "Settings", "Notifications and Privacy", "0123456789", "$1,234.56", "Tapped 14 times"]
let weights: [(String, UIFont.Weight)] = [("regular", .regular), ("medium", .medium), ("semibold", .semibold), ("bold", .bold)]
var rows: [String] = []
for size in [11, 12, 13, 15, 16, 17, 20, 22, 24, 28, 34, 48] {
    for (name, weight) in weights {
        for text in texts {
            let width = NSAttributedString(string: text, attributes: [.font: UIFont.systemFont(ofSize: CGFloat(size), weight: weight)]).size().width
            rows.append("{\"ios\": \"\(CommandLine.arguments[1])\", \"size\": \(size), \"weight\": \"\(name)\", \"text\": \"\(text)\", \"width\": \(width)}")
        }
    }
}
print(rows.joined(separator: ",\n"))
