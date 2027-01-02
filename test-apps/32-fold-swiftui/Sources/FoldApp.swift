import SwiftUI

@main
struct FoldApp: App {
    var body: some Scene { WindowGroup { Page(name: UserDefaults.standard.string(forKey: "page") ?? "areas") } }
}

/// One page for each `-page`.
struct Page: View {
    let name: String

    var body: some View {
        switch name {
        case "areas-title": NavigationStack { Facts().navigationTitle("Title").navigationBarTitleDisplayMode(.inline) }
        case "areas-large": NavigationStack { Rows().navigationTitle("Large title") }
        case "keyboard": KeyboardPage()
        case "hinge": HingePage()
        case "bar-1": ButtonsPage(count: 1)
        case "bar-3": ButtonsPage(count: 3)
        case "bar-6": ButtonsPage(count: 6)
        case "bar-12": ButtonsPage(count: 12)
        case "bar-kinds": ButtonKindsPage()
        case "bar-bottom": BottomPage()
        case "bar-level": ButtonsPage(count: 3).toolbarVerticalBehavior(.disabled)
        case "tabs-3": TabsPage(count: 3)
        case "tabs-6": TabsPage(count: 6)
        case "tabs-buttons": TabsPage(count: 3, buttons: 3)
        case "search": SearchPage()
        case "sheet", "sheet-medium", "cover", "alert", "dialog", "popover", "menu": OverPage(kind: name)
        case "split": SplitPage()
        case "split-3": ThreeColumnsPage()
        case "arrange": ArrangePage(overlay: false)
        case "arrange-overlay": ArrangePage(overlay: true)
        case "gray": Color.gray.ignoresSafeArea()
        default: Facts()
        }
    }
}

/// The sizes a view gets, as text in the middle of its place. The blue area is inside the safe area, the red lines
/// are the reserved regions.
struct Facts: View {
    var name = "view"
    @Environment(\.horizontalSizeClass) private var horizontal
    @Environment(\.verticalSizeClass) private var vertical

    var body: some View {
        GeometryReader { place in
            let margins = place.contentMargins(for: .container)
            let regions = [("division", ReservedRegion.Kind.division), ("occlusion", .occlusion)].flatMap { name, kind in
                place.reservedRegions(kind: kind, options: [.includeInactive]).map { (name, $0.frame, $0.isActive) }
            }
            let lines = [
                "\(name) \(text(place.frame(in: .global)))",
                "safe \(text(place.safeAreaInsets))",
                "margins \(text(margins))",
                "classes \(text(horizontal)) x \(text(vertical))",
            ] + regions.map { "\($0.0) \(text($0.1)) \($0.2 ? "active" : "inactive")" }
            ZStack(alignment: .topLeading) {
                Color.blue.opacity(0.1)
                ForEach(regions.indices, id: \.self) { index in
                    Rectangle().stroke(.red, lineWidth: 1).frame(width: regions[index].1.width, height: regions[index].1.height)
                        .offset(x: regions[index].1.minX, y: regions[index].1.minY)
                }
                Text(lines.joined(separator: "\n")).font(.system(size: 11, design: .monospaced)).padding(8)
                    .accessibilityIdentifier("facts-\(name)")
            }
        }
    }

    private func text(_ rect: CGRect) -> String { text([rect.minX, rect.minY, rect.width, rect.height]) }
    private func text(_ edges: EdgeInsets) -> String { text([edges.top, edges.leading, edges.bottom, edges.trailing]) }
    private func text(_ numbers: [CGFloat]) -> String { numbers.map { String(format: "%g", ($0 * 100).rounded() / 100) }.joined(separator: " ") }
    private func text(_ size: UserInterfaceSizeClass?) -> String { size == .regular ? "regular" : size == .compact ? "compact" : "none" }
}

struct Rows: View {
    var body: some View {
        List(1..<31) { Text("Row \($0)") }.accessibilityIdentifier("rows")
    }
}

struct KeyboardPage: View {
    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        NavigationStack {
            VStack {
                TextField("Name", text: $text).textFieldStyle(.roundedBorder).focused($isFocused).padding().accessibilityIdentifier("field")
                Facts()
            }
            .navigationTitle("Keyboard").navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// Every change of the hinge as a line, newest first, with the size of the window at that moment.
struct HingePage: View {
    @State private var lines: [String] = []
    @State private var size = CGSize.zero

    var body: some View {
        VStack(alignment: .leading) {
            Text("Window \(Int(size.width)) x \(Int(size.height))").font(.headline).accessibilityIdentifier("window")
            ForEach(lines.indices, id: \.self) { Text(lines[$0]) }
            Spacer()
        }
        .font(.system(size: 13, design: .monospaced))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0; add("size \(Int($0.width)) x \(Int($0.height))") }
        .onHingeChange { _, new in
            guard let hinge = new.hinge else { return add("no hinge") }
            let status = hinge.status == .closed ? "closed" : hinge.status == .partiallyOpen ? "partly" : hinge.status == .fullyOpen ? "open" : "unknown"
            add("\(String(format: "%.1f", hinge.angle.degrees)) \(status)")
        }
    }

    private func add(_ line: String) { lines = Array(([line] + lines).prefix(20)) }
}
