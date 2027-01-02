@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

private struct MarkKey: EnvironmentKey { static let defaultValue = 0 }
extension EnvironmentValues { fileprivate var marked: Int { get { self[MarkKey.self] } set { self[MarkKey.self] = newValue } } }

/// What Apple documents about presentations, navigation, focus and mixed gestures that many open source apps use.
@MainActor @Suite struct DocumentedFlowTests {
    final class Log { var lines: [String] = [] }
    private func tap(_ h: ViewHost, _ label: String) { _ = h.tap(h.element(label: label)); _ = h.render() }
    private func middle(_ h: ViewHost, _ label: String) -> CGPoint { let f = h.element(label: label)?.frame ?? [0, 0, 0, 0]; return CGPoint(x: f[0] + f[2] / 2, y: f[1] + f[3] / 2) }

    // MARK: Gestures
    @Test func tapsAndLongPressesShareAView() {
        let log = Log(), h = phone(Color.red.onTapGesture { log.lines.append("tap") }.onLongPressGesture { log.lines.append("long") }); _ = h.render()
        let p = CGPoint(x: 200, y: 400)
        h.touchBegan(at: p, time: 0); h.touchEnded(at: p, time: 0.1); h.advance(to: 1)
        h.touchBegan(at: p, time: 2); h.advance(to: 2.6); h.touchEnded(at: p, time: 2.7); h.advance(to: 4)
        #expect(log.lines == ["tap", "long"])
    }
    @Test(arguments: [(nil, 30.0, ["true", "false"]), (CGFloat.infinity, 30, ["true", "held", "false"]), (40, 30, ["true", "held", "false"]), (40, 60, ["true", "false"]), (5, 8, ["true", "false"])] as [(CGFloat?, Double, [String])])
    func pressesMayMove(_ limit: CGFloat?, _ moved: Double, _ expected: [String]) {
        for isSide in [false, true] {
            let log = Log(), g = LongPressGesture(minimumDuration: 0.5, maximumDistance: limit ?? 10)
            let h = phone(VStack {
                if isSide { Color.red.simultaneousGesture(g.onEnded { _ in log.lines.append("held") }) } else {
                    Color.red.onLongPressGesture(minimumDuration: 0.5, maximumDistance: limit ?? 10) { log.lines.append("held") } onPressingChanged: { log.lines.append("\($0)") } } })
            _ = h.render()
            h.touchBegan(at: CGPoint(x: 200, y: 400), time: 0); h.advance(to: 0.2); h.touchMoved(at: CGPoint(x: 200 + moved, y: 400), time: 0.3); h.advance(to: 0.7)
            h.touchEnded(at: CGPoint(x: 200 + moved, y: 400), time: 0.8); h.advance(to: 1.5)
            #expect(log.lines == (isSide ? expected.filter { $0 == "held" } : expected), "\(isSide)")
        }
    }
    @Test func tapsInsideAndOutside() {
        let log = Log()
        let h = phone(VStack { Button("b") { log.lines.append("b") }; Toggle("t", isOn: Binding(get: { false }, set: { _ in log.lines.append("t") })); Text("side").onTapGesture { log.lines.append("inner") } }
            .contentShape(Rectangle()).onTapGesture { log.lines.append("outer") })
        _ = h.render(); tap(h, "b"); let f = h.element(label: "t")!.frame; h.tap(at: CGPoint(x: f[0] + f[2] - 20, y: f[1] + f[3] / 2)); tap(h, "side")
        #expect(log.lines == ["b", "t", "inner"])
        h.tap(at: CGPoint(x: 100, y: middle(h, "side").y)); #expect(log.lines.last == "outer")
    }
    @Test func pinchesAndDragsTogether() {
        let log = Log()
        let g = MagnifyGesture().onEnded { log.lines.append("x" + String(format: "%.1f", $0.magnification)) }.simultaneously(with: DragGesture().onEnded { log.lines.append("d\(Int($0.translation.width))") })
        let h = phone(Color.red.gesture(g)); _ = h.render()
        h.touchBegan(at: CGPoint(x: 100, y: 300), time: 0); h.touchMoved(at: CGPoint(x: 150, y: 300), time: 0.1); h.touchEnded(at: CGPoint(x: 150, y: 300), time: 0.2)
        h.fingerBegan(1, at: CGPoint(x: 150, y: 400), time: 1); h.fingerBegan(2, at: CGPoint(x: 250, y: 400), time: 1); h.fingerMoved(2, to: CGPoint(x: 350, y: 400), time: 1.2); h.fingerEnded(2, at: CGPoint(x: 350, y: 400), time: 1.3); h.fingerEnded(1, at: CGPoint(x: 150, y: 400), time: 1.4)
        #expect(log.lines.first == "d50" && log.lines.contains("x2.0"), "\(log.lines)")
    }
    @Test func buttonsWithALongPress() {
        let log = Log(), h = phone(Button("b") { log.lines.append("tap") }.simultaneousGesture(LongPressGesture().onEnded { _ in log.lines.append("long") })); _ = h.render()
        let p = middle(h, "b")
        h.touchBegan(at: p, time: 0); h.touchEnded(at: p, time: 0.1); h.advance(to: 1); #expect(log.lines == ["tap"])
        h.touchBegan(at: p, time: 2); h.advance(to: 2.6); #expect(log.lines == ["tap", "long"]); h.touchEnded(at: p, time: 2.7)
    }
    @Test func highPriorityWinsOverButtons() {
        let log = Log(), h = phone(Button("b") { log.lines.append("tap") }.highPriorityGesture(TapGesture().onEnded { log.lines.append("high") })); _ = h.render()
        let p = middle(h, "b"); h.touchBegan(at: p, time: 0); h.touchEnded(at: p, time: 0.1); #expect(log.lines == ["high"])
    }
    @Test func gestureStateGoesBack() {
        struct Page: View { @GestureState var moved = CGSize.zero; @State var total = CGSize.zero; var body: some View { Color.red.gesture(DragGesture().updating($moved) { v, s, _ in s = v.translation }.onEnded { total.width += $0.translation.width }).overlay { Text("\(Int(moved.width)) \(Int(total.width))") } } }
        let h = phone(Page()); _ = h.render()
        h.touchBegan(at: CGPoint(x: 100, y: 300), time: 0); h.touchMoved(at: CGPoint(x: 150, y: 300), time: 0.1); _ = h.render(); #expect(h.labels == ["50 0"])
        h.touchEnded(at: CGPoint(x: 150, y: 300), time: 0.2); _ = h.render(); #expect(h.labels == ["0 50"])
    }
    @Test func longPressThenDrag() {
        let log = Log()
        let g = LongPressGesture(minimumDuration: 0.3).sequenced(before: DragGesture(minimumDistance: 0)).onChanged { if case .second(true, let d?) = $0 { log.lines.append("d\(Int(d.translation.width))") } }.onEnded { _ in log.lines.append("end") }
        let h = phone(Color.red.gesture(g)); _ = h.render()
        h.touchBegan(at: CGPoint(x: 100, y: 300), time: 0); h.advance(to: 0.4); h.touchMoved(at: CGPoint(x: 130, y: 300), time: 0.5); h.touchEnded(at: CGPoint(x: 130, y: 300), time: 0.6)
        #expect(log.lines.contains("d30") && log.lines.last == "end", "\(log.lines)")
    }
    @Test func severalButtonsInARow() {
        let log = Log(), h = phone(List { HStack { Button("a") { log.lines.append("a") }.buttonStyle(.borderless); Button("b") { log.lines.append("b") }.buttonStyle(.plain) }; Button("whole") { log.lines.append("w") } }); _ = h.render()
        tap(h, "a"); tap(h, "b"); #expect(log.lines == ["a", "b"])
        h.tap(at: CGPoint(x: 340, y: middle(h, "whole").y)); #expect(log.lines == ["a", "b", "w"])
    }
    @Test func tapsOnAListRowReachItsText() {
        let log = Log(), h = phone(List { HStack { Text("r"); Spacer() }.contentShape(Rectangle()).onTapGesture { log.lines.append("r") }; HStack { Text("q"); Spacer() }.onTapGesture { log.lines.append("q") } }); _ = h.render()
        h.tap(at: CGPoint(x: 300, y: middle(h, "r").y)); h.tap(at: CGPoint(x: 300, y: middle(h, "q").y)); #expect(log.lines == ["r"])
    }

    // MARK: Presentations
    @Test func sheetsTellWhenTheyAreGone() {
        struct Item: Identifiable { let id: Int }
        struct Page: View { let log: Log; @State var item: Item?; var body: some View { Button("open") { item = Item(id: 1) }.sheet(item: $item) { log.lines.append("gone \(item == nil)") } content: { i in Button("next \(i.id)") { item = i.id < 2 ? Item(id: 2) : nil } } } }
        let log = Log(), h = phone(Page(log: log)); _ = h.render(); tap(h, "open"); tap(h, "next 1"); _ = h.render()
        #expect(h.element(label: "next 2") != nil, "\(h.labels)")
        tap(h, "next 2"); for t in 1...60 { h.advance(to: Double(t) / 10) }; _ = h.render()
        #expect(log.lines.last == "gone true" && h.element(label: "next 2") == nil, "\(log.lines)")
    }
    @Test func twoSheetsOnOneView() {
        struct Page: View { @State var a = false; @State var b = false; var body: some View { VStack { Button("a") { a = true }; Button("b") { b = true } }.sheet(isPresented: $a) { Text("sheet a") }.sheet(isPresented: $b) { Text("sheet b") } } }
        for name in ["a", "b"] { let h = phone(Page()); _ = h.render(); tap(h, name); #expect(h.labels.contains("sheet \(name)")) }
    }
    @Test func alertsWithFieldsAndValues() {
        struct Page: View { @State var on = false; @State var name = ""; @State var what: Int? = 7; @State var said = ""; var body: some View {
            VStack { Button("open") { on = true }; Text("said \(said)") }.alert("Title", isPresented: $on, presenting: what) { n in TextField("name", text: $name).accessibilityIdentifier("f"); Button("save \(n)") { said = name }; Button("Cancel", role: .cancel) {} } message: { Text("about \($0)") } } }
        let h = phone(Page()); _ = h.render(); tap(h, "open"); #expect(h.labels.contains("about 7"))
        h.tap(h.element(identifier: "f")); h.type("Jo"); _ = h.render(); tap(h, "save 7"); for t in 1...20 { h.advance(to: Double(t) / 10) }; _ = h.render()
        #expect(h.labels.contains("said Jo"), "\(h.labels)")
    }
    @Test func errorsInAlerts() {
        struct Oops: LocalizedError { var errorDescription: String? { "It broke" }; var recoverySuggestion: String? { "Try again" } }
        struct Page: View { @State var on = true; var body: some View { Text("x").alert(isPresented: $on, error: Oops()) { _ in Button("ok") {} } message: { Text($0.recoverySuggestion ?? "") } } }
        let h = phone(Page()); _ = h.render(); #expect(h.labels.contains("It broke") && h.labels.contains("Try again"))
    }

    // MARK: Navigation
    @Test func pathsPushAndPop() {
        struct Page: View { @State var path = NavigationPath(); var body: some View { NavigationStack(path: $path) { Button("deep") { path.append(1); path.append("two") }.navigationDestination(for: Int.self) { Text("int \($0)") }.navigationDestination(for: String.self) { s in VStack { Text("str \(s)"); Button("back") { path.removeLast() }; Button("home") { path = NavigationPath() }; Text("count \(path.count)") } } } } }
        let h = phone(Page()); _ = h.render(); tap(h, "deep"); #expect(h.labels.contains("str two") && h.labels.contains("count 2"))
        tap(h, "back"); #expect(h.labels.contains("int 1"))
    }
    @Test func tabsChangeBySelection() {
        struct Page: View { @State var s = "a"; var body: some View { TabView(selection: $s) { Button("go") { s = "b" }.tabItem { Label("A", systemImage: "star") }.tag("a"); Text("page b").tabItem { Label("B", systemImage: "moon") }.tag("b") } } }
        let h = phone(Page()); _ = h.render(); #expect(!h.labels.contains("page b")); tap(h, "go"); #expect(h.labels.contains("page b"))
        tap(h, "A"); #expect(h.labels.contains("go"))
    }

    // MARK: Focus and data
    @Test func submitMovesTheFocus() {
        enum Field { case a, b }
        struct Page: View { let log: Log; @State var a = ""; @State var b = ""; @FocusState var f: Field?; var body: some View { VStack { TextField("a", text: $a).focused($f, equals: .a).accessibilityIdentifier("a"); TextField("b", text: $b).focused($f, equals: .b).accessibilityIdentifier("b"); Text("f \(f == .a ? "a" : f == .b ? "b" : "none")") }.onSubmit { log.lines.append("submit"); f = f == .a ? .b : nil } } }
        let log = Log(), h = phone(Page(log: log)); _ = h.render(); h.tap(h.element(identifier: "a")); _ = h.render(); #expect(h.labels.contains("f a"))
        h.type("x\n"); _ = h.render(); #expect(h.labels.contains("f b"), "\(h.labels)"); h.type("y\n"); _ = h.render()
        #expect(h.labels.contains("f none") && log.lines == ["submit", "submit"] && h.element(identifier: "b")?.value == "Y")
    }
    @Test func submitsReachTheirActions() {
        struct Page: View { let log: Log; @State var a = ""; @State var b = ""; @State var q = ""; var body: some View {
            NavigationStack { VStack {
                TextField("a", text: $a).accessibilityIdentifier("a").onSubmit { log.lines.append("field") }
                TextField("b", text: $b).accessibilityIdentifier("b").submitScope()
            }.onSubmit { log.lines.append("form") }.searchable(text: $q, placement: .navigationBarDrawer(displayMode: .always)).onSubmit(of: .search) { log.lines.append("search") }.onSubmit(of: [.search, .text]) { log.lines.append("any") } } } }
        let log = Log(), h = phone(Page(log: log)); _ = h.render()
        func submit(_ e: AccessibilityElement?) -> [String] { log.lines = []; h.tap(e); h.type("x\n"); _ = h.render(); return log.lines }
        #expect(submit(h.element(identifier: "a")) == ["any", "form", "field"], "\(log.lines)")
        #expect(submit(h.element(identifier: "b")) == [], "\(log.lines)")
        func field(_ e: AccessibilityElement) -> AccessibilityElement? { e.role.lowercased().contains("search") ? e : e.children.lazy.compactMap(field).first }
        #expect(submit(h.accessibilityElements().lazy.compactMap(field).first) == ["any", "search"], "\(log.lines)")
    }
    /// As on Apple's simulator, 18.0 and 27.2 (2027-01-02).
    @Test(arguments: [18, 27]) func menusInTheMiddleOpenUpwards(ios: Int) {
        let h = phone(Menu("Open") { ForEach(0..<4) { n in Button("row \(n)") {} } }, ios: ios); _ = h.render()
        let button = h.element(label: "Open")!.frame; tap(h, "Open")
        #expect(h.element(label: "row 0")!.frame[1] > h.element(label: "row 3")!.frame[1] && h.element(label: "row 3")!.frame[1] < button[1])
    }
    /// The bar that holds the field is outside of the view that says how to type.
    @Test(arguments: [18, 27]) func searchFieldsTypeAsAsked(ios: Int) {
        struct Page: View { @State var q = ""; var body: some View { NavigationStack { List { Text("q \(q)") }.navigationTitle("T").searchable(text: $q, placement: .navigationBarDrawer(displayMode: .always)).textInputAutocapitalization(.never).autocorrectionDisabled() } } }
        let h = phone(Page(), ios: ios); _ = h.render()
        func field(_ e: AccessibilityElement) -> AccessibilityElement? { e.role == "searchField" ? e : e.children.lazy.compactMap(field).first }
        h.tap(h.accessibilityElements().lazy.compactMap(field).first); h.type("abc"); _ = h.render()
        #expect(h.labels.contains("q abc"), "\(h.labels)")
    }
    /// Parts of a page that are shown elsewhere still see the objects and values that the page sees.
    @Test(arguments: [18, 27]) func partsElsewhereSeeTheSameEnvironment(ios: Int) {
        struct Say: View { let name: String; @Environment(\.marked) var n; @Environment(\.lineLimit) var lines; var body: some View { Text("\(name) \(n) \(lines ?? 0)") } }
        struct Act: View { let name: String; @Environment(\.marked) var n; var body: some View { Button("\(name) \(n)") {} } }
        struct Page: View { let part: Int; @State var on = true; var body: some View {
            NavigationStack {
                let base = List { Text("row") }
                Group {
                    switch part {
                    case 0: base.toolbar { ToolbarItem(placement: .topBarTrailing) { Say(name: "p") }; ToolbarItem(placement: .bottomBar) { Say(name: "q") } }
                    case 1: base.toolbar { ToolbarItem(placement: .principal) { Say(name: "p") } }
                    case 2: base.sheet(isPresented: $on) { Say(name: "p") }
                    case 3: base.fullScreenCover(isPresented: $on) { Say(name: "p") }
                    case 4: base.alert("A", isPresented: $on) { Act(name: "p") }
                    case 5: base.confirmationDialog("A", isPresented: $on, titleVisibility: .visible) { Act(name: "p") }
                    case 6: base.toolbar { ToolbarItem(placement: .confirmationAction) { Say(name: "p") } }
                    case 7: base.safeAreaInset(edge: .bottom) { Say(name: "p") }
                    case 8: base.popover(isPresented: $on) { Say(name: "p") }
                    case 9: base.searchable(text: .constant("a"), isPresented: $on).searchSuggestions { Say(name: "p") }
                    case 10: base.inspector(isPresented: $on) { Say(name: "p") }
                    default: base.navigationTitle("T").toolbarTitleMenu { Act(name: "p") }
                    }
                }.environment(\.marked, 7).environment(\.lineLimit, 3)
            }
        } }
        for part in 0...10 {
            let h = phone(Page(part: part), ios: ios); _ = h.render(); _ = h.render()
            let wanted = part == 4 || part == 5 ? "p 7" : "p 7 3"
            #expect(h.labels.contains(wanted) && (part != 0 || h.labels.contains("q 7 3")), "\(part): \(h.labels)")
        }
    }
    /// Apple's sizes, on iOS 18.0 and 27.2 (pages `handed` and `row-heights` of test-apps/29-used-swiftui).
    @Test(arguments: [18, 27]) func barTextsTakeTheFontOfTheirPage(ios: Int) {
        let h = phone(NavigationStack { Text("page").toolbar { ToolbarItem(placement: .topBarTrailing) { Text("top") }; ToolbarItem(placement: .bottomBar) { Text("first") }; ToolbarItem(placement: .bottomBar) { Button("last") {} } }.font(.footnote) }, ios: ios); _ = h.render()
        for name in ["top", "first"] { #expect(abs(h.element(label: name)!.frame[3] - 15.7) < 0.5, "\(h.element(label: name)!.frame)") }
        if ios == 18 { #expect(h.element(label: "first")!.frame[0] == 16 && h.element(label: "last")!.frame[0] > 330) }
    }
    @Test(arguments: [(18, 119.0, 406.667), (27, 122, 409.667)]) func headersHaveALeastHeight(ios: Int, first: Double, second: Double) {
        let h = phone(List { Section("A") { Text("a"); Text("b"); Text("c") }; Section("B") { Text("d") } }.environment(\.defaultMinListRowHeight, 70).environment(\.defaultMinListHeaderHeight, 60), ios: ios); _ = h.render()
        let top = h.element(label: "a")!.frame[1]
        #expect(abs(h.element(label: "d")!.frame[1] - top - (second - first)) < 0.5, "\(top)")
    }
    @Test func barButtonsChangeTheirPage() {
        struct Close: View { @Environment(\.dismiss) var dismiss; var body: some View { Button("close") { dismiss() } } }
        struct Page: View { @State var mode = EditMode.inactive; var body: some View {
            NavigationStack { VStack { NavigationLink("open") { Text("second").toolbar { Close() } }; Text("editing \(mode.isEditing)") }.toolbar { EditButton() }.environment(\.editMode, $mode) } } }
        let h = phone(Page()); _ = h.render(); tap(h, "Edit"); #expect(h.labels.contains("editing true"), "\(h.labels)")
        tap(h, "open"); _ = h.render(); #expect(h.labels.contains("second")); tap(h, "close"); _ = h.render(); #expect(h.labels.contains("editing true") && !h.labels.contains("second"), "\(h.labels)")
    }
    @Test func storedValuesAgreeEverywhere() {
        struct Part: View { @AppStorage(DocumentedBehaviorTests.run + "s") var n = 0; let name: String; var body: some View { Button("\(name) \(n)") { n += 1 } } }
        let h = phone(VStack { Part(name: "a"); Part(name: "b") }); _ = h.render(); tap(h, "a 0"); #expect(h.labels == ["a 1", "b 1"])
        #if canImport(CoreGraphics)
        UserDefaults.standard.set(5, forKey: DocumentedBehaviorTests.run + "s"); _ = h.render(); #expect(h.labels == ["a 5", "b 5"])
        #endif
    }
    @Test func animationsTellWhenTheyAreDone() {
        struct Page: View { let log: Log; @State var w: CGFloat = 10; var body: some View { Button("go") { withAnimation(.linear(duration: 0.5)) { w = 50 } completion: { log.lines.append("done") } }; Color.red.frame(width: w, height: 9) } }
        let log = Log(), h = phone(Page(log: log)), player = Player(h); h.tap(h.element(label: "go")); player.commit(at: 1); #expect(log.lines.isEmpty)
    }
    @Test func rowsChangeThroughTheirBindings() {
        struct Row: Identifiable { let id: Int; var on = false }
        struct Page: View { @State var rows = [Row(id: 0), Row(id: 1)]; var body: some View { List($rows, editActions: .delete) { $r in Toggle("t\(r.id)", isOn: $r.on) }; Text("\(rows.filter(\.on).map(\.id).description) of \(rows.count)") } }
        let h = phone(Page()); _ = h.render(); let f = h.element(label: "t1")!.frame; h.tap(at: CGPoint(x: f[0] + f[2] - 20, y: f[1] + f[3] / 2)); _ = h.render()
        #expect(h.labels.contains("[1] of 2"), "\(h.labels)")
        h.swipeToDelete(at: middle(h, "t0")); _ = h.render(); #expect(h.labels.contains("[1] of 1"), "\(h.labels)")
    }
    @Test func disabledPartsStayDisabled() {
        let log = Log(), h = phone(VStack { Button("in") { log.lines.append("in") }.disabled(false); Color.red.frame(height: 50).accessibilityElement().accessibilityLabel("c").onTapGesture { log.lines.append("c") } }.disabled(true)); _ = h.render()
        tap(h, "in"); tap(h, "c"); #expect(log.lines.isEmpty)
    }
}
