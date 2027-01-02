import Foundation
@testable @_spi(Host) import SwiftUI
import Testing

/// Older and less common names that open source apps use.
@MainActor @Suite struct NamesTests {
    struct Sheets: View {
        @State var shows = false
        @State var result = "none"
        var body: some View {
            VStack {
                Text(result)
                Button("Open") { shows = true }
            }
            .actionSheet(isPresented: $shows) {
                ActionSheet(title: Text("Sort by"), message: nil, buttons: [.default(Text("Score")) { result = "score" }, .cancel { result = "cancelled" }])
            }
        }
    }
    @Test func actionSheetRunsItsButtonsAndCloses() {
        let host = phone(Sheets())
        host.tap(host.element(label: "Open"))
        #expect(host.labels.contains("Sort by") && host.labels.contains("Cancel"))
        host.tap(host.element(label: "Score"))
        #expect(host.labels.contains("score"))
        #expect(!host.labels.contains("Sort by"))
    }
    struct Links: View {
        @State var chosen: String?
        var body: some View {
            NavigationView {
                VStack {
                    Text("chosen: \(chosen ?? "nothing")")
                    NavigationLink(destination: Button("Close") { chosen = nil }, tag: "a", selection: $chosen) { Text("Row a") }
                    NavigationLink(destination: Text("Screen b"), tag: "b", selection: $chosen) { Text("Row b") }
                }
            }
        }
    }
    @Test func linksFollowTheirSelection() {
        let host = phone(Links())
        host.tap(host.element(label: "Row a"))
        #expect(host.labels.contains("Close"))
        host.tap(host.element(label: "Close"))
        #expect(host.labels.contains("chosen: nothing"))
        host.tap(host.element(label: "Row b"))
        #expect(host.labels.contains("Screen b"))
    }
    struct Picks: View {
        @State var chosen: Set<Int> = []
        @State var mode = EditMode.active
        var body: some View {
            VStack {
                Text("sum \(chosen.reduce(0, +))")
                List(selection: $chosen) { ForEach([1, 2, 4], id: \.self) { Text("row \($0)") } }.environment(\.editMode, $mode)
            }
        }
    }
    @Test func editModePicksSeveralRows() {
        let host = phone(Picks())
        host.tap(host.element(label: "row 1")); host.tap(host.element(label: "row 4"))
        #expect(host.labels.contains("sum 5"))
        host.tap(host.element(label: "row 1"))
        #expect(host.labels.contains("sum 4"))
    }
    @Test func explicitCenterStaysInsideTheStack() {
        // As measured on iOS: the red box is in the plain center.
        let host = host(300, 200, VStack(spacing: 0) {
            HStack(spacing: 0) { Box("a", 20, 20); Box("b", 20, 20).alignmentGuide(VerticalAlignment.center) { $0[.bottom] } }
            Color.clear
        }.overlay { Box("mark", 20, 20) })
        #expect(host.frame("mark") == [140, 90, 20, 20])
        #expect(host.frame("a")![1] != host.frame("b")![1])
    }
    struct Held: View {
        @GestureState var state = "idle"
        @State var ended = "no"
        var body: some View {
            Text("\(state) \(ended)").frame(width: 300, height: 200).contentShape(Rectangle())
                .gesture(LongPressGesture(minimumDuration: 0.3).sequenced(before: DragGesture())
                    .updating($state) { value, state, _ in
                        switch value {
                        case .first(true): state = "pressing"
                        case .second(true, let drag): state = drag.map { "moved \(Int($0.translation.width))" } ?? "held"
                        default: state = "idle"
                        }
                    }
                    .onEnded { if case .second(_, let drag?) = $0 { ended = "by \(Int(drag.translation.width))" } })
        }
    }
    @Test func dragFollowsALongPress() {
        let host = host(300, 200, Held())
        host.touchBegan(at: CGPoint(x: 50, y: 50), time: 0)
        #expect(host.labels.contains("pressing no"))
        host.advance(to: 0.4)
        #expect(host.labels.contains("held no"))
        host.touchMoved(at: CGPoint(x: 90, y: 50), time: 0.5)
        #expect(host.labels.contains("moved 40 no"))
        host.touchEnded(at: CGPoint(x: 90, y: 50), time: 0.6)
        #expect(host.labels.contains("idle by 40"))
        // Moving too soon does nothing.
        host.touchBegan(at: CGPoint(x: 50, y: 50), time: 2)
        host.touchMoved(at: CGPoint(x: 90, y: 50), time: 2.1)
        host.touchEnded(at: CGPoint(x: 90, y: 50), time: 2.2)
        host.advance(to: 3)
        #expect(host.labels.contains("idle by 40"))
        // Lifting without a drag goes back too.
        host.touchBegan(at: CGPoint(x: 50, y: 50), time: 4)
        host.advance(to: 4.5)
        host.touchEnded(at: CGPoint(x: 50, y: 50), time: 4.6)
        host.advance(to: 5)
        #expect(host.labels.contains("idle by 40"))
    }
    @Test func placeholdersHideTheText() {
        let host = host(300, 200, VStack { Text("secret").redacted(reason: .placeholder); Text("open") })
        func texts(_ node: RenderNode) -> [String] {
            var own: [String] = []
            if case .text(let text) = node.content { own = [text.string] }
            return own + node.children.flatMap(texts)
        }
        #expect(texts(host.render()) == ["open"])
    }
    @Test func looserAndTighterLines() {
        let env = EnvironmentValues(), title = Font.title.resolve(in: env).leading
        #expect(Font.title.leading(.loose).resolve(in: env).leading == title + 2 && Font.title.leading(.tight).resolve(in: env).leading == max(0, title - 2))
        #expect(SwiftUICore.Font.system(size: 11).leading(.tight).resolve(in: env).leading == 0)
    }
    /// Packages wrap any transition in one of their own, by Apple's requirement.
    @Test func aWrappedTransitionStaysWhatItIs() {
        struct Wrapper: NavigationTransition {
            let inner: any NavigationTransition
            func _outputs(for inputs: _NavigationTransitionInputs) -> _NavigationTransitionOutputs { inner._outputs(for: inputs) }
        }
        struct Page: View {
            @Namespace var space
            let seen: (Bool, Bool) -> Void
            var body: some View {
                let _ = seen(Wrapper(inner: .zoom(sourceID: 1, in: space))._source != nil, Wrapper(inner: .automatic)._source == nil)
                Text("Page")
            }
        }
        var found: [Bool] = []
        _ = host(300, 200, Page { found = [$0, $1] }).render()
        #expect(found == [true, true])
    }
    @Test func gestureStepsAndSystemColorsByName() {
        func width(_ value: _EndedGesture<DragGesture>.Value) -> CGFloat { value.translation.width }
        _ = DragGesture().onEnded { _ = width($0) }
        #expect(Color(.tertiarySystemFill).resolve(in: EnvironmentValues()).opacity == 0.12)
    }
    /// Beside many buttons and without a title between, the words of the back button go and its arrow stays.
    @Test func backButtonGivesWayToManyButtons() {
        func words(_ buttons: Int) -> Int {
            let view = NavigationSplitView(preferredCompactColumn: .constant(.detail)) { Text("Side").navigationTitle("Long words") } detail: {
                Text("Detail").navigationTitle("Library").toolbar { ToolbarItemGroup(placement: .topBarTrailing) { ForEach(0..<buttons) { _ in Button {} label: { Image(systemName: "plus") } } } }
            }
            func count(_ node: RenderNode) -> Int {
                var own = 0
                if case .text(let text) = node.content, text.string == "Long words" { own = 1 }
                return own + node.children.map(count).reduce(0, +)
            }
            return count(phone(view).render())
        }
        #expect(words(1) == 1 && words(7) == 0)
    }
}
