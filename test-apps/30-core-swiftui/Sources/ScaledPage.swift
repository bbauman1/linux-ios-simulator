import SwiftUI

private struct Measures: View {
    @ScaledMetric private var body10 = 10.0
    @ScaledMetric(relativeTo: .largeTitle) private var title10 = 10.0
    @ScaledMetric(relativeTo: .caption2) private var small10 = 10.0
    @ScaledMetric private var body44 = 44.0
    @ScaledMetric(relativeTo: .headline) private var head17 = 17.0
    let name: String
    var body: some View {
        Text("\(name): " + [body10, title10, small10, body44, head17].map { String(format: "%.2f", $0) }.joined(separator: " ")).font(.system(size: 12))
    }
}

/// Numbers that grow with the text size.
struct ScaledPage: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("body 10, largeTitle 10, caption2 10, body 44, headline 17").font(.system(size: 12))
            ForEach(DynamicTypeSize.allCases, id: \.self) { Measures(name: "\($0)").dynamicTypeSize($0) }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
