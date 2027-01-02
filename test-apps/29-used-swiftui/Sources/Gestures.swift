import SwiftUI

/// A box at a fixed place on the screen, so that scripts can drag from it on every phone.
private struct Box: View {
    let name: String, color: Color, x: CGFloat, y: CGFloat
    init(_ name: String, _ color: Color, x: CGFloat, y: CGFloat) { self.name = name; self.color = color; self.x = x; self.y = y }
    var body: some View { Text(name).font(.caption).frame(width: 160, height: 80).background(color.opacity(0.4)) }
}
private extension View {
    func placed(x: CGFloat, y: CGFloat) -> some View { offset(x: x, y: y).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading) }
}
private struct Board<Content: View>: View {
    let log: EventLog
    @ViewBuilder let content: Content
    var body: some View {
        ZStack(alignment: .topLeading) { content; LogText(log: log).padding(.top, 560).padding(.leading, 20) }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).ignoresSafeArea()
    }
}

private extension Gesture where Value == DragGesture.Value {
    /// Notes where a drag begins, its first distance and its end.
    func noted(_ name: String, in log: EventLog, began: Binding<Bool>) -> some Gesture {
        onChanged { value in if !began.wrappedValue { began.wrappedValue = true; log.add("\(name) begins at \(short(value.startLocation))") } }
            .onEnded { value in began.wrappedValue = false; log.add("\(name) ends \(short(value.translation)) at \(short(value.location))") }
    }
}

struct GesturesPage: View {
    @StateObject private var log = EventLog()
    @State private var began = [false, false, false, false]
    @GestureState private var moved = CGSize.zero
    @GestureState private var isHeld = false
    var body: some View {
        Board(log: log) {
            Box("drag", .blue, x: 0, y: 0).gesture(DragGesture().noted("drag", in: log, began: $began[0])).accessibilityIdentifier("drag").placed(x: 20, y: 80)
            Box("drag from 0", .green, x: 0, y: 0).gesture(DragGesture(minimumDistance: 0, coordinateSpace: .global).noted("zero", in: log, began: $began[1])).accessibilityIdentifier("zero").placed(x: 200, y: 80)
            Box("drag from 60", .orange, x: 0, y: 0).gesture(DragGesture(minimumDistance: 60).noted("far", in: log, began: $began[2])).accessibilityIdentifier("far").placed(x: 20, y: 180)
            Box("moves along", .pink, x: 0, y: 0).offset(moved)
                .gesture(DragGesture().updating($moved) { value, state, _ in state = value.translation }.onEnded { _ in log.add("along ends") })
                .onChange(of: moved == .zero) { _, isBack in log.add(isBack ? "along is back" : "along left") }
                .accessibilityIdentifier("along").placed(x: 200, y: 180)
            Box("one or two taps", .teal, x: 0, y: 0).onTapGesture(count: 2) { log.add("two taps") }.onTapGesture { log.add("one tap") }.accessibilityIdentifier("taps").placed(x: 20, y: 280)
            Box("long press", .purple, x: 0, y: 0).onLongPressGesture(minimumDuration: 0.5) { log.add("long press") } onPressingChanged: { log.add("pressing \($0)") }
                .accessibilityIdentifier("long").placed(x: 200, y: 280)
            Box("press, then drag", .red, x: 0, y: 0)
                .gesture(LongPressGesture(minimumDuration: 0.3).onEnded { _ in log.add("press done") }.sequenced(before: DragGesture()).updating($isHeld) { value, state, _ in
                    if case .second(true, _) = value { state = true }
                }.onEnded { value in
                    if case .second(_, let drag) = value { log.add("sequence ends \(drag.map { short($0.translation) } ?? "without a drag")") } else { log.add("sequence ends early") }
                })
                .onChange(of: isHeld) { _, new in log.add("held \(new)") }
                .accessibilityIdentifier("sequence").placed(x: 20, y: 380)
            Box("tap with a place", .brown, x: 0, y: 0).onTapGesture(coordinateSpace: .global) { log.add("tap at \(short($0))") }.accessibilityIdentifier("place").placed(x: 200, y: 380)
        }
    }
}

/// Which one wins when a view and what is around it both want the finger.
struct NestedGesturesPage: View {
    @StateObject private var log = EventLog()
    @State private var began = [false, false, false, false]
    private func inner(_ name: String) -> some View { Text(name).font(.caption).frame(width: 110, height: 44).background(Color.white.opacity(0.7)) }
    private func outer<V: View>(_ color: Color, @ViewBuilder _ content: () -> V) -> some View { content().frame(width: 160, height: 80).background(color.opacity(0.4)).contentShape(Rectangle()) }
    var body: some View {
        Board(log: log) {
            outer(.blue) { inner("gesture").onTapGesture { log.add("inner tap") }.accessibilityIdentifier("plain") }
                .onTapGesture { log.add("outer tap") }.placed(x: 20, y: 80)
            outer(.green) { inner("simultaneous").onTapGesture { log.add("inner tap") }.accessibilityIdentifier("both") }
                .simultaneousGesture(TapGesture().onEnded { log.add("outer simultaneous") }).placed(x: 200, y: 80)
            outer(.orange) { inner("high priority").onTapGesture { log.add("inner tap") }.accessibilityIdentifier("high") }
                .highPriorityGesture(TapGesture().onEnded { log.add("outer high") }).placed(x: 20, y: 180)
            outer(.pink) { Button { log.add("button") } label: { inner("button") }.accessibilityIdentifier("button") }
                .onTapGesture { log.add("around the button") }.placed(x: 200, y: 180)
            outer(.teal) { Button { log.add("button") } label: { inner("button + tap") }.simultaneousGesture(TapGesture().onEnded { log.add("tap on button") }).accessibilityIdentifier("button-both") }
                .placed(x: 20, y: 280)
            outer(.purple) { Button { log.add("button") } label: { inner("button + press") }.simultaneousGesture(LongPressGesture().onEnded { _ in log.add("press on button") }).accessibilityIdentifier("button-press") }
                .placed(x: 200, y: 280)
            outer(.red) { inner("drag in drag").gesture(DragGesture().noted("inner", in: log, began: $began[0])) }
                .gesture(DragGesture().noted("outer", in: log, began: $began[1])).placed(x: 20, y: 380)
            outer(.brown) { inner("both drag").gesture(DragGesture().noted("inner", in: log, began: $began[2])) }
                .simultaneousGesture(DragGesture().noted("outer", in: log, began: $began[3])).placed(x: 200, y: 380)
        }
    }
}

/// Gestures of rows in a scroll view, which wants the finger too.
struct ScrolledGesturesPage: View {
    @StateObject private var log = EventLog()
    @State private var began = [false, false, false]
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 10) {
                    row("drag", .blue).gesture(DragGesture().noted("drag", in: log, began: $began[0]))
                    row("simultaneous", .green).simultaneousGesture(DragGesture().noted("both", in: log, began: $began[1]))
                    row("high", .orange).highPriorityGesture(DragGesture().noted("high", in: log, began: $began[2]))
                    row("tap", .pink).onTapGesture { log.add("tap") }
                    row("press", .purple).onLongPressGesture { log.add("long press") }
                    ForEach(0..<8) { row("row \($0)", .gray) }
                }
            }
            .frame(height: 440).clipped()
            LogText(log: log).padding().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(.top, 80).ignoresSafeArea()
    }
    private func row(_ name: String, _ color: Color) -> some View { Text(name).frame(maxWidth: .infinity).frame(height: 70).background(color.opacity(0.4)).accessibilityIdentifier(name) }
}

/// The order in which preferences, changes and published values arrive.
struct ChangesPage: View {
    private struct Names: PreferenceKey { static let defaultValue: [String] = []; static func reduce(value: inout [String], nextValue: () -> [String]) { value += nextValue() } }
    private final class Model: ObservableObject { @Published var count = 0 }
    @StateObject private var log = EventLog()
    @StateObject private var model = Model()
    @State private var number = 0
    @State private var hasMore = false
    var body: some View {
        VStack(spacing: 12) {
            VStack {
                Text("a").preference(key: Names.self, value: ["a"])
                HStack { Text("b").preference(key: Names.self, value: ["b"]); Text("c").preference(key: Names.self, value: ["c"]) }
                if hasMore { Text("d").preference(key: Names.self, value: ["d"]) }
                Text("e").preference(key: Names.self, value: ["lost"]).preference(key: Names.self, value: ["e"])
                VStack { Text("f").preference(key: Names.self, value: ["f"]) }.transformPreference(Names.self) { $0.append("after f") }
            }
            .onPreferenceChange(Names.self) { [log] names in MainActor.assumeIsolated { log.add("names \(names.joined(separator: " "))") } }
            Button("Count") { number += 1; model.count += 1; log.add("action ends") }.accessibilityIdentifier("count")
            Button("More") { hasMore.toggle() }.accessibilityIdentifier("more")
            Button("Twice") { number += 1; number += 1 }.accessibilityIdentifier("twice")
            LogText(log: log).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding()
        .onReceive(model.$count) { log.add("received \($0), model has \(model.count)") }
        .onChange(of: number) { old, new in log.add("number \(old) to \(new)") }
        .onChange(of: model.count, initial: true) { old, new in log.add("count \(old) to \(new)") }
        .task(id: number) { log.add("task \(number)") }
    }
}
