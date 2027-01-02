import SwiftUI

/// What a container offered, in order, such as "a 120 nil".
private final class Offers: @unchecked Sendable {
    nonisolated(unsafe) static var all: [String: [String]] = [:]
    static func add(_ grid: String, _ text: String) {
        if all[grid]?.last != text { all[grid, default: []].append(text) }
    }
}
private func short(_ v: CGFloat?) -> String { v.map { $0 == .infinity ? "inf" : String(format: $0 == $0.rounded() ? "%.0f" : "%.1f", $0) } ?? "nil" }

/// As wide as it is offered, between two limits. With `words` it is higher the narrower it gets, as a text is.
private struct Cell: Layout {
    let grid: String, name: String, least: CGFloat, ideal: CGFloat, most: CGFloat, words: Bool
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        Offers.add(grid, "\(name) \(short(proposal.width)) \(short(proposal.height))")
        let width = min(max(proposal.width ?? ideal, least), most)
        return CGSize(width: width, height: words ? (most / max(width, 1)).rounded(.up) * 10 : 20)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        Offers.add(grid, "\(name) put \(short(bounds.width)) \(short(bounds.height))")
        for view in subviews { view.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size)) }
    }
}
private struct Probe: View {
    let grid: String, name: String, least: CGFloat, ideal: CGFloat, most: CGFloat, words: Bool
    init(_ grid: String, _ name: String, _ least: CGFloat, _ ideal: CGFloat, _ most: CGFloat, words: Bool = false) {
        (self.grid, self.name, self.least, self.ideal, self.most, self.words) = (grid, name, least, ideal, most, words)
    }
    var body: some View { Cell(grid: grid, name: name, least: least, ideal: ideal, most: most, words: words) { Color.teal } }
}

/// How a grid shares its width between its columns: every offer that its cells get, in order.
struct GridsPage: View {
    var which = 0
    @State private var offers: [String: [String]] = [:]

    private func two(_ id: String) -> some View {
        Grid(horizontalSpacing: 1, verticalSpacing: 1) {
            GridRow { Probe(id, "a", 50, 80, 80, words: true); Probe(id, "b", 60, 90, 90, words: true) }
            GridRow { Probe(id, "c", 30, 70, 70, words: true); Probe(id, "d", 90, 320, 320, words: true) }
        }
    }
    private func three(_ id: String) -> some View {
        Grid(horizontalSpacing: 1, verticalSpacing: 1) {
            GridRow { Probe(id, "a", 10, 40, 300); Probe(id, "b", 20, 50, 60); Probe(id, "c", 0, 30, 100) }
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if which == 0 {
                three("wide").frame(width: 302, height: 40)
                three("narrow").frame(width: 92).fixedSize(horizontal: false, vertical: true)
                three("free").fixedSize()
            } else {
                two("fixed").frame(width: 301).fixedSize(horizontal: false, vertical: true)
                two("high").frame(width: 301, height: 90)
                VStack { two("stack"); Color.yellow.frame(height: 5) }.frame(width: 301, height: 120)
            }
            Button("Show") { offers = Offers.all }
            ForEach(offers.sorted { $0.key < $1.key }, id: \.key) { Text("\($0.key): \($0.value.joined(separator: ", "))").font(.system(size: 9)) }
        }
        .padding(.horizontal, 10)
    }
}

/// The same with texts, as apps show tables. The sizes of the cells are in the accessibility tree.
struct GridTextsPage: View {
    private func cell(_ text: String) -> some View {
        Text(text).fixedSize(horizontal: false, vertical: true).padding(.vertical, 5).padding(.horizontal, 13)
            .border(.gray)
    }
    private var two: some View {
        Grid(horizontalSpacing: 1, verticalSpacing: 1) {
            GridRow { cell("Command").bold(); cell("Description").bold() }
            GridRow { cell("git status"); cell("List all new or modified files") }
            GridRow { cell("git diff"); cell("Show file differences that haven't been staged") }
        }
    }
    private var four: some View {
        Grid(horizontalSpacing: 1, verticalSpacing: 1) {
            GridRow { cell("Default").bold(); cell("Leading").bold(); cell("Center").bold(); cell("Trailing").bold() }
            GridRow { ForEach(["git status", "git status ", "git  status", " git status"], id: \.self) { cell($0) } }
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            two.fixedSize(horizontal: false, vertical: true)
            two
            four.fixedSize(horizontal: false, vertical: true)
            four
            Grid { GridRow { Text("One short"); Text("A much longer text that needs several lines"); Text("Two words") } }.border(.red)
        }
        .frame(width: 341)
    }
}

/// Where a label puts its icon beside a title of several lines.
struct LabelsPage: View {
    @State private var places: [String: String] = [:]
    private func measured<V: View>(_ name: String, _ view: V) -> some View {
        view.onGeometryChange(for: String.self) { short($0.frame(in: .global)) } action: { places[name] = $0 }
    }
    private func label<I: View>(_ name: String, lines: Int = 2, _ icon: I) -> some View {
        Label {
            measured("\(name) title", Text((1...lines).map { "line \($0)" }.joined(separator: "\n")))
        } icon: { measured("\(name) icon", icon) }
    }
    @ViewBuilder private func labels(_ place: String) -> some View {
        label("\(place) text", Text("9."))
        label("\(place) small text", Text("9.").font(.caption))
        label("\(place) symbol", Image(systemName: "star"))
        label("\(place) square", Color.red.frame(width: 10, height: 10))
        label("\(place) large", Color.green.frame(width: 40, height: 40))
        label("\(place) large 1", lines: 1, Color.green.frame(width: 40, height: 40))
        Label { VStack(alignment: .leading, spacing: 0) { measured("\(place) stack title", Text("first")); Text("second").font(.title) } } icon: { measured("\(place) stack icon", Text("8.")) }
        Label { measured("\(place) color title", Color.blue.frame(width: 50, height: 50)) } icon: { measured("\(place) color icon", Text("7.")) }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) { labels("plain") }
                List { labels("list") }.frame(height: 430)
            }
            ForEach(places.sorted { $0.key < $1.key }, id: \.key) { Text("\($0.key): \($0.value)").font(.system(size: 9)).frame(height: 9) }
        }
    }
}

/// How much room a list leaves at its sides, by its own width.
struct ListWidthsPage: View {
    @State private var places: [Int: [String]] = [:]
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach([240, 300, 320, 360, 374, 375, 380, 385, 389, 390, 393], id: \.self) { width in
                List {
                    Text("\(width)").onGeometryChange(for: String.self) { short($0.frame(in: .global)) } action: { places[width, default: ["", ""]][0] = $0 }
                        .listRowBackground(Color.yellow.onGeometryChange(for: String.self) { short($0.frame(in: .global)) } action: { places[width, default: ["", ""]][1] = $0 })
                }
                .listStyle(.insetGrouped).frame(width: CGFloat(width), height: 52)
            }
            ForEach(places.sorted { $0.key < $1.key }, id: \.key) { Text("\($0.key): text \($0.value[0]), row \($0.value[1])").font(.system(size: 9)).frame(height: 9) }
        }
    }
}

/// How cells over several columns share the width with the others.
struct GridSpansPage: View {
    private let long = "A longer text that needs several lines here"
    private func box(_ color: Color, _ width: CGFloat) -> some View { color.frame(width: width, height: 20) }
    var body: some View {
        VStack(spacing: 8) {
            Grid(horizontalSpacing: 4, verticalSpacing: 4) { Text("A title over all columns"); GridRow { Text(long); box(.green, 50) } }.border(.red)
            Grid(horizontalSpacing: 4, verticalSpacing: 4) { Divider(); GridRow { Text(long); box(.green, 50) } }.border(.red)
            Grid(horizontalSpacing: 4, verticalSpacing: 4) { Divider().gridCellUnsizedAxes(.horizontal); GridRow { Text(long); box(.green, 50) } }.border(.red)
            Grid(horizontalSpacing: 4, verticalSpacing: 4) { GridRow { Text("Two columns wide").gridCellColumns(2); box(.blue, 30) }; GridRow { Text(long); box(.green, 50); Text("End") } }.border(.red)
            Grid(horizontalSpacing: 4, verticalSpacing: 4) { GridRow { Text(long).gridCellColumns(2); box(.blue, 30) }; GridRow { Text("One two three four"); box(.green, 50); Text("End") } }.border(.red)
            Grid(horizontalSpacing: 4, verticalSpacing: 4) { GridRow { Color.orange.frame(height: 20); box(.green, 50) } }.border(.red)
            Grid(horizontalSpacing: 4, verticalSpacing: 4) { GridRow { Color.orange; box(.green, 50) } }.frame(height: 30).border(.red)
            Grid(horizontalSpacing: 4, verticalSpacing: 4) { GridRow { Color.orange; box(.green, 50) }; GridRow { Color.purple.gridCellColumns(2) } }.frame(height: 50).border(.red)
        }
        .frame(width: 300)
    }
}
