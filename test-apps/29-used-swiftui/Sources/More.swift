import SwiftUI

/// Single taps next to double taps. Each line says how long after the finger lifted it came, in tenths of a second.
struct MoreTapsPage: View {
    @StateObject private var log = EventLog()
    @State private var lifted = Date()
    private func add(_ line: String) { log.add("\(line) after \(Int((Date().timeIntervalSince(lifted) * 10).rounded()))") }
    private func cell<V: View>(_ name: String, x: CGFloat, y: CGFloat, @ViewBuilder _ content: () -> V) -> some View {
        content().simultaneousGesture(DragGesture(minimumDistance: 0).onEnded { _ in lifted = Date() }).accessibilityIdentifier(name).placed(x: x, y: y)
    }
    var body: some View {
        Board(log: log) {
            cell("inner-two", x: 20, y: 80) { Box("two inside, one outside", .blue, x: 0, y: 0).onTapGesture(count: 2) { add("a two") }.onTapGesture { add("a one") } }
            cell("inner-one", x: 200, y: 80) { Box("one inside, two outside", .green, x: 0, y: 0).onTapGesture { add("b one") }.onTapGesture(count: 2) { add("b two") } }
            cell("exclusive", x: 20, y: 180) {
                Box("two exclusively before one", .orange, x: 0, y: 0).gesture(TapGesture(count: 2).onEnded { add("c two") }.exclusively(before: TapGesture().onEnded { add("c one") }))
            }
            cell("together", x: 200, y: 180) {
                Box("two and one together", .pink, x: 0, y: 0).gesture(TapGesture(count: 2).onEnded { add("d two") }.simultaneously(with: TapGesture().onEnded { add("d one") }))
            }
            cell("label", x: 20, y: 280) { Button { add("e button") } label: { Box("two in a button", .teal, x: 0, y: 0).onTapGesture(count: 2) { add("e two") } } }
            cell("parent", x: 200, y: 280) {
                Box("two in a tapped stack", .purple, x: 0, y: 0).onTapGesture(count: 2) { add("f two") }.padding(1).background(.yellow).onTapGesture { add("f one") }
            }
        }
    }
}

/// How far the finger may move while it presses.
struct PressesPage: View {
    @StateObject private var log = EventLog()
    private func box(_ name: String, _ color: Color, _ distance: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        Box(name, color, x: 0, y: 0).onLongPressGesture(minimumDuration: 0.8, maximumDistance: distance) { log.add("\(name) held") } onPressingChanged: { log.add("\(name) \($0)") }.placed(x: x, y: y)
    }
    var body: some View {
        Board(log: log) {
            box("usual", .blue, 10, x: 20, y: 80)
            box("40", .green, 40, x: 200, y: 80)
            box("any", .orange, .infinity, x: 20, y: 180)
            Box("tap and press", .pink, x: 0, y: 0).onTapGesture { log.add("tap") }.onLongPressGesture { log.add("press") }.placed(x: 200, y: 180)
        }
    }
}

/// What `including:` leaves of the gestures inside.
struct MasksPage: View {
    @StateObject private var log = EventLog()
    private func cell(_ name: String, _ mask: GestureMask, y: CGFloat) -> some View {
        HStack(spacing: 4) {
            Text("tap").frame(width: 70, height: 44).background(.white.opacity(0.7)).onTapGesture { log.add("\(name) inner") }
            Button { log.add("\(name) button") } label: { Text("button").frame(width: 70, height: 44).background(.white.opacity(0.7)) }
            Color.gray.frame(width: 70, height: 44)
        }
        .frame(width: 340, height: 80).background(.blue.opacity(0.3)).gesture(TapGesture().onEnded { log.add("\(name) outer") }, including: mask).placed(x: 20, y: y)
    }
    var body: some View {
        Board(log: log) { cell("all", .all, y: 80); cell("gesture", .gesture, y: 180); cell("subviews", .subviews, y: 280); cell("none", .none, y: 380) }
    }
}

struct RowHeightsPage: View {
    var body: some View {
        List {
            Section("Least 20") { Text("Text").listRowInsets(EdgeInsets()); Text("Usual insets"); Color.teal.frame(height: 5).listRowInsets(EdgeInsets()) }.environment(\.defaultMinListRowHeight, 20)
            Section("Least header 60") {
                Text("Line from 40").alignmentGuide(.listRowSeparatorLeading) { _ in 40 }
                Text("Line to 100").alignmentGuide(.listRowSeparatorTrailing) { _ in 100 }
                Text("Last")
            }
        }
        .environment(\.defaultMinListRowHeight, 70).environment(\.defaultMinListHeaderHeight, 60)
    }
}

struct WeightsPage: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Regular weight")
            Text("Bold text setting").environment(\.legibilityWeight, .bold)
            Text("Semibold, bold setting").fontWeight(.semibold).environment(\.legibilityWeight, .bold)
            Label("Symbol, bold setting", systemImage: "star").environment(\.legibilityWeight, .bold)
            Text("Compressed").fontWidth(.compressed)
            Text("Condensed").fontWidth(.condensed)
            Text("Expanded").fontWidth(.expanded)
            Text("Serif").fontDesign(.serif)
            Text("Rounded").fontDesign(.rounded)
            Text("Monospaced").fontDesign(.monospaced)
            Label("Title and icon", systemImage: "star").labelStyle(.titleAndIcon)
            Label("Title only", systemImage: "star").labelStyle(.titleOnly)
            HStack { ForEach([0, 0.3, 0.6, 1], id: \.self) { Image(systemName: "wifi", variableValue: $0) } }.font(.title)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).padding()
    }
}

struct FillsPage: View {
    private let points: [SIMD2<Float>] = [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [0.7, 0.4], [1, 0.5], [0, 1], [0.5, 1], [1, 1]]
    private func card<V: View>(@ViewBuilder _ content: () -> V) -> some View { content().frame(width: 165, height: 90) }
    var body: some View {
        Grid(horizontalSpacing: 12, verticalSpacing: 12) {
            GridRow {
                card { MeshGradient(width: 3, height: 3, points: points, colors: [.red, .orange, .yellow, .green, .white, .cyan, .blue, .purple, .pink]) }
                card { Ellipse().fill(EllipticalGradient(colors: [.yellow, .red])) }
            }
            GridRow {
                card { Rectangle().fill(AngularGradient(colors: [.red, .blue, .red], center: .center)) }
                card { Rectangle().fill(RadialGradient(colors: [.white, .blue], center: .topLeading, startRadius: 10, endRadius: 120)) }
            }
            GridRow {
                card { ZStack { Color.orange; Color.blue.frame(width: 80).blendMode(.hardLight) } }
                card { ZStack { Color.orange; Color.blue.frame(width: 80).blendMode(.darken) } }
            }
            GridRow {
                card { ZStack { Circle().fill(.orange); Color.blue.frame(height: 30).blendMode(.sourceAtop) }.compositingGroup() }
                card { Rectangle().strokeBorder(.purple, style: StrokeStyle(lineWidth: 6, lineCap: .round, dash: [12, 12], dashPhase: 6)) }
            }
            GridRow {
                card { Color.orange.saturation(0.4).brightness(0.1).contrast(1.3) }
                card { LinearGradient(colors: [.red, .blue], startPoint: .leading, endPoint: .trailing).hueRotation(.degrees(90)).grayscale(0.3) }
            }
        }
        .padding(.top, 20).frame(maxHeight: .infinity, alignment: .top)
    }
}

private struct MarkKey: EnvironmentKey { static let defaultValue = "none" }
extension EnvironmentValues { fileprivate var mark: String { get { self[MarkKey.self] } set { self[MarkKey.self] = newValue } } }
private struct Says: View {
    let name: String
    @Environment(\.mark) private var mark
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.lineLimit) private var lines
    @Environment(\.font) private var font
    var body: some View { Text("\(name) \(mark) \(isEnabled ? "on" : "off") \(lines ?? 0) \(font == nil ? "-" : "font")").accessibilityIdentifier(name) }
}
/// What parts of a page that are shown elsewhere see of the values set around the page, inside the navigation stack.
struct HandedPage: View {
    @State private var opens = false
    @State private var opensItem: Int?
    @State private var text = ""
    @StateObject private var log = EventLog()
    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Says(name: "page")
                Button("Open") { opens = true }.disabled(false).accessibilityIdentifier("open")
                NavigationLink("Link") { Says(name: "link") }.accessibilityIdentifier("link-button")
                NavigationLink("Value", value: 3).accessibilityIdentifier("value-button")
                TextField("Field", text: $text).onSubmit { log.add("inner") }.accessibilityIdentifier("field")
                LogText(log: log)
            }
            .navigationTitle("Handed on").navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: $opens) { Says(name: "shown") }
            .navigationDestination(for: Int.self) { _ in Says(name: "value") }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Says(name: "a") }
                ToolbarItem(placement: .bottomBar) { Says(name: "bottom") }
                ToolbarItem(placement: .bottomBar) { Button("Button") {} }
            }
            .onSubmit { log.add("outer") }
            .environment(\.mark, "marked").lineLimit(3).font(.footnote).tint(.red)
        }
    }
}
/// A page that is disabled as a whole.
struct HandedOffPage: View {
    var body: some View {
        NavigationStack {
            Says(name: "page").navigationTitle("Off").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Save") {} }; ToolbarItem(placement: .bottomBar) { Says(name: "bottom") } }
                .disabled(true)
        }
    }
}
