import SwiftUI

private struct Bounds: PreferenceKey {
    static let defaultValue: [String: Anchor<CGRect>] = [:]
    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) { value.merge(nextValue()) { $1 } }
}
private struct Order: PreferenceKey {
    static let defaultValue = ""
    static func reduce(value: inout String, nextValue: () -> String) { value += nextValue() }
}
private struct Weight: LayoutValueKey { static let defaultValue = 1.0 }

/// Shares the width by weight.
private struct Shares: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { proposal.replacingUnspecifiedDimensions(by: CGSize(width: 100, height: 20)) }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let all = subviews.map { $0[Weight.self] }.reduce(0, +)
        var x = bounds.minX
        for view in subviews {
            let width = bounds.width * view[Weight.self] / all
            view.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(width: width, height: bounds.height))
            x += width
        }
    }
}

/// Where views are, in several coordinate spaces and through anchors.
struct PlacesPage: View {
    @State private var facts: [String: String] = [:]

    private func probe(_ name: String, _ color: Color = .blue) -> some View {
        color.onGeometryChange(for: [String].self) { proxy in
            ["local \(short(proxy.frame(in: .local)))", "outer \(short(proxy.frame(in: .named("outer"))))", "global \(short(proxy.frame(in: .global)))"]
        } action: { for line in $0 { facts["\(name) \(line.split(separator: " ")[0])"] = line } }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                probe("plain").frame(width: 50, height: 30)
                probe("moved", .green).frame(width: 50, height: 30).offset(x: 5, y: 7)
                probe("turned", .orange).frame(width: 50, height: 30).rotationEffect(.degrees(90))
                probe("scaled", .pink).frame(width: 50, height: 30).scaleEffect(0.5)
            }
            .padding(20)
            .background(.gray.opacity(0.2))
            .coordinateSpace(.named("outer"))

            ForEach(facts.keys.sorted(), id: \.self) { key in Text("\(key): \(facts[key]!)").font(.system(size: 10)) }

            HStack(spacing: 12) {
                Color.blue.frame(width: 40, height: 20).anchorPreference(key: Bounds.self, value: .bounds) { ["a": $0] }
                Color.red.frame(width: 60, height: 20).padding(.top, 10).transformAnchorPreference(key: Bounds.self, value: .bounds) { $0["b"] = $1 }
                Color.green.frame(width: 30, height: 20).scaleEffect(2).anchorPreference(key: Bounds.self, value: .bounds) { ["c": $0] }
            }
            .padding(8)
            .overlayPreferenceValue(Bounds.self, alignment: .topLeading) { found in
                GeometryReader { proxy in
                    let text = found.keys.sorted().map { "\($0) \(short(proxy[found[$0]!]))" }.joined(separator: " | ")
                    Text(text).font(.system(size: 10)).offset(y: 44)
                }
            }
            .padding(.bottom, 20)

            // The order in which preferences are joined, and who sees them.
            ZStack {
                Color.clear.preference(key: Order.self, value: "1")
                Color.clear.preference(key: Order.self, value: "2").overlay { Color.clear.preference(key: Order.self, value: "o") }.background { Color.clear.preference(key: Order.self, value: "b") }
                Color.clear.preference(key: Order.self, value: "3").zIndex(-1)
            }
            .frame(height: 4)
            .overlayPreferenceValue(Order.self, alignment: .topLeading) { Text("order \($0)").font(.system(size: 10)).fixedSize() }
            .padding(.bottom, 14)

            Shares {
                Color.blue.overlay { GeometryReader { Text("w \(short($0.size))").font(.system(size: 10)) } }.layoutValue(key: Weight.self, value: 2)
                Color.orange.overlay { GeometryReader { Text("w \(short($0.size))").font(.system(size: 10)) } }
            }
            .frame(height: 20)

            // What stacks offer: the least flexible view first, the rest in equal shares.
            HStack(spacing: 0) {
                GeometryReader { Text(short($0.size)).font(.system(size: 9)) }.border(.red)
                GeometryReader { Text(short($0.size)).font(.system(size: 9)) }.frame(maxWidth: 70).border(.green)
                GeometryReader { Text(short($0.size)).font(.system(size: 9)) }.frame(minWidth: 180).border(.blue)
                GeometryReader { Text(short($0.size)).font(.system(size: 9)) }.layoutPriority(-1).frame(minWidth: 20).border(.black)
            }
            .frame(height: 24)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
