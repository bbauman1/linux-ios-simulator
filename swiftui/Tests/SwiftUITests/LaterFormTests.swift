@testable @_spi(Host) import SwiftUI
import Combine
import Foundation
import Testing

@MainActor @Suite(.serialized) struct LaterFormTests {
    // MARK: Arrangements

    private struct Halves<S: ArrangementViewStyle>: View {
        let style: S, ratio: CGFloat?
        var body: some View {
            ArrangementView { Color.red.accessibilityElement().accessibilityLabel("first").splitArrangementLayoutRatio(ratio) } secondary: { Color.blue.accessibilityElement().accessibilityLabel("second") }
                .arrangementViewStyle(style)
        }
    }
    private func frame(_ host: ViewHost, _ label: String) -> [Double]? { host.element(label: label)?.frame.map { Double($0) } }
    @Test func aSplitSharesTheLongerSide() {
        let high = phone(Halves(style: .split, ratio: nil).frame(width: 200, height: 400))
        #expect(frame(high, "first")?[3] == 200 && frame(high, "second")?[3] == 200 && frame(high, "first")?[2] == 200)
        let wide = phone(Halves(style: .automatic, ratio: 0.25).frame(width: 400, height: 200))
        #expect(frame(wide, "first")?[2] == 100 && frame(wide, "second")?[2] == 300 && frame(wide, "second")?[3] == 200)
        let only = phone(Halves(style: .split.axes(.horizontal), ratio: nil).frame(width: 200, height: 400))
        #expect(frame(only, "first")?[3] == 400 && only.element(label: "second") == nil)
    }
    @Test func anOverlayGivesBothAllRoom() {
        let host = phone(Halves(style: .overlay, ratio: nil).frame(width: 200, height: 400))
        #expect(frame(host, "first") == frame(host, "second") && frame(host, "first")?[3] == 400)
    }

    // MARK: Copy, cut and paste

    #if canImport(CoreTransferable)
    private struct Items: View {
        @State var items = ["one", "two"]
        var body: some View {
            Text(items.joined(separator: ",")).copyable(items)
                .cuttable(for: String.self) { defer { items = [] }; return items }
                .pasteDestination(for: String.self) { items += $0 } validator: { $0.filter { $0 != "no" } }
        }
    }
    @Test func keysCopyCutAndPasteItems() {
        let old = TextEditing.clipboard
        defer { TextEditing.clipboard = old }
        var text = ""
        TextEditing.clipboard = ({ text }, { text = $0 })
        let host = phone(Items())
        host.pressKey("command+c")
        #expect(text == "one\ntwo")
        host.pressKey("command+v")
        #expect(host.labels.contains("one,two,one,two"))
        host.pressKey("command+x")
        #expect(text == "one\ntwo\none\ntwo")
        // Something copied elsewhere is one text, and the validator can refuse it.
        text = "no"
        host.pressKey("command+v")
        text = "yes"
        host.pressKey("command+v")
        #expect(host.labels.contains("yes"))
    }
    #endif

    // MARK: The question before a sheet closes

    private struct SheetPage: View {
        @State var shows = false; @State var saved = 0
        var body: some View {
            VStack { Button("Show") { shows = true }; Text("saved \(saved)") }
                .sheet(isPresented: $shows) { Text("inside").dismissalConfirmationDialog("Discard?", shouldPresent: true) { Button("Save") { saved += 1 } } }
        }
    }
    @Test func aSheetAsksBeforeItCloses() {
        var time = 0.0
        let host = phone(SheetPage())
        func press(_ label: String) { host.tap(host.element(label: label)); time += 2; host.advance(to: time) }
        func swipe() {
            host.touchBegan(at: CGPoint(x: 200, y: 90), time: time)
            for i in 1...10 { host.touchMoved(at: CGPoint(x: 200, y: 90 + 71 * Double(i)), time: time + Double(i) / 10) }
            host.touchEnded(at: CGPoint(x: 200, y: 800), time: time + 1.5)
            time += 4; host.advance(to: time)
        }
        press("Show")
        #expect(host.labels.contains("inside"))
        swipe()
        #expect(host.labels.contains("inside") && host.labels.contains("Discard?"))
        press("Cancel")
        #expect(host.labels.contains("inside") && !host.labels.contains("Discard?"))
        swipe(); press("Save")
        #expect(!host.labels.contains("inside") && host.labels.contains("saved 1"))
        press("Show"); swipe(); press("Close")
        #expect(!host.labels.contains("inside") && host.labels.contains("saved 1"))
    }

    // MARK: Toolbars and scenes

    @Test func theOverflowMenuOpens() {
        let host = phone(NavigationStack { Text("page").toolbarOverflowMenu { Button("Archive") {} } })
        #expect(!host.labels.contains("Archive"))
        host.tap(host.control(label: "More"))
        host.advance(to: 2)
        #expect(host.labels.contains("Archive"))
    }
    @Test func prioritiesLieBetweenTheirNeighbors() {
        typealias P = ToolbarItemVisibilityPriority
        #expect(P(higherThan: .low) != .low && P(higherThan: .low) != .automatic && P(higherThan: .low) != P(lowerThan: .automatic) && P(lowerThan: .high) == P(lowerThan: .high))
    }
    private struct Scenes: App {
        var body: some Scene {
            AssistiveAccess { Text("assistive") }
            if ProcessInfo.processInfo.environment["NOT_SET_HERE"] != nil { WindowGroup { Text("rare") } }
            WindowGroup { Setting() }.defaultAppStorage(UserDefaults(suiteName: "small-forms")!).transformEnvironment(\.lineLimit) { $0 = 3 }
        }
    }
    private struct Setting: View { @Environment(\.lineLimit) var limit; var body: some View { Text("main \(limit ?? 0)") } }
    @Test func scenesThatAreNotThereAreSkipped() {
        #expect(phone(windowView(of: Scenes().body)).labels.contains("main 3"))
    }

    // MARK: Values

    @Test func settingsCanBeRead() {
        struct Reader: View {
            @Environment(\.buttonSizing) var sizing; @Environment(\.symbolVariableValueMode) var mode; @Environment(\.toolbarTitleAlignment) var alignment; @Environment(\.springLoadingBehavior) var loading
            var body: some View { Text(sizing == .flexible && mode == .draw && alignment == .leading && loading == .enabled ? "all" : "some") }
        }
        #expect(phone(Reader().buttonSizing(.flexible).symbolVariableValueMode(.draw).toolbarTitleAlignment(.leading).springLoadingBehavior(.enabled)).labels.contains("all"))
        #expect(phone(Reader()).labels.contains("some"))
    }
    @Test func smallValues() {
        #expect(HorizontalAlignment.leading.combineExplicit([10, nil, 20]) == 15 && VerticalAlignment.top.combineExplicit([nil, nil]) == nil)
        #expect(ContentSizeCategory.large > .small && ContentSizeCategory.large >= .large && ContentSizeCategory.small <= .large)
        let radii = RectangleCornerRadii(topLeading: 1, bottomLeading: 2, bottomTrailing: 3, topTrailing: 4)
        #expect(radii[.topLeading] == 1 && radii[.bottomLeading] == 2 && radii[.bottomTrailing] == 3 && radii[.topTrailing] == 4)
    }
    private struct Counter: View {
        let subject: PassthroughSubject<Int, Never>
        @State var sum = 0
        @GestureState var isDown = false
        var body: some View {
            VStack {
                SubscriptionView(content: Text("sum \(sum)"), publisher: subject) { sum += $0 }
                Text(isDown ? "down" : "up").frame(width: 100, height: 100).gesture(DragGesture(minimumDistance: 0).updating($isDown) { _, state, _ in state = true })
            }
        }
    }
    @Test func subscriptionsAndGestureStates() {
        let subject = PassthroughSubject<Int, Never>(), host = phone(Counter(subject: subject))
        #expect(host.labels.contains("sum 0"))
        subject.send(4); subject.send(3)
        host.update()
        #expect(host.labels.contains("sum 7"))
        let box = host.element(label: "up")!.frame, center = CGPoint(x: box[0] + box[2] / 2, y: box[1] + box[3] / 2)
        host.touchBegan(at: center, time: 1); host.touchMoved(at: CGPoint(x: center.x + 5, y: center.y), time: 1.1)
        host.update()
        #expect(host.labels.contains("down"))
        host.touchEnded(at: center, time: 1.2)
        host.update()
        #expect(host.labels.contains("up"))
    }
    private struct Boxed: GroupBoxStyle { func makeBody(configuration: Configuration) -> some View { VStack { Text("styled"); GroupBox(configuration) } } }
    @Test func aGroupBoxInsideItsOwnStyle() {
        let labels = phone(GroupBox("Title") { Text("content") }.groupBoxStyle(Boxed())).labels
        #expect(labels.filter { $0 == "styled" }.count == 1 && labels.contains("content") && labels.contains("Title"))
    }
}
