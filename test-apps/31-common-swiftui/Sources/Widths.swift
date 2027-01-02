import SwiftUI

/// Notes how wide its one child wants to be.
private struct Measure: Layout {
    nonisolated(unsafe) static var found: [String: CGFloat] = [:]
    let name: String
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        Self.found[name] = subviews[0].sizeThatFits(.unspecified).width
        return .zero
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { subviews[0].place(at: CGPoint(x: -5000, y: 0), proposal: .unspecified) }
}

/// The system font in its four widths, and how wide each letter is in points at 17 points.
struct WidthsPage: View {
    private static let widths: [(String, Font.Width)] = [("compressed", .compressed), ("condensed", .condensed), ("standard", .standard), ("expanded", .expanded)]
    private static let letters = (32...126).map { String(UnicodeScalar($0)!) }
    private static let weights: [(String, Font.Weight)] = [("regular", .regular), ("bold", .bold), ("black", .black)]
    @State private var shown: [String] = []
    private func key(_ width: String, _ weight: String, _ letter: String) -> String { "\(width) \(weight) \(letter)" }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Self.widths, id: \.0) { width in
                    Text("Hamburg 2027").font(.system(size: 34, weight: .bold).width(width.1))
                    Text("The quick brown fox jumps").fontWidth(width.1)
                    Text("Small text of 12 points").font(.caption).fontWidth(width.1)
                }
                Button("Show") {
                    shown = Self.widths.flatMap { width in Self.weights.map { weight in
                        "\(width.0) \(weight.0): " + Self.letters.map { String(format: "%.2f", (Measure.found[key(width.0, weight.0, $0)] ?? -1) / 40) }.joined(separator: " ")
                    } }
                }
                ForEach(shown, id: \.self) { Text($0).font(.system(size: 6)) }
                ForEach(Self.widths, id: \.0) { width in
                    ForEach(Self.weights, id: \.0) { weight in
                        ForEach(Self.letters, id: \.self) { letter in
                            Measure(name: key(width.0, weight.0, letter)) { Text(verbatim: String(repeating: letter, count: 40)).font(.system(size: 17, weight: weight.1).width(width.1)) }
                                .accessibilityHidden(true)  // on iOS 18.0 so many labels leave the tree empty
                        }
                    }
                }
            }
            .padding()
        }
    }
}
