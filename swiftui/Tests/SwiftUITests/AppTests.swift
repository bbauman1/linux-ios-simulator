@testable @_spi(Host) import SwiftUI
import Testing
import ExampleApps

@MainActor @Suite struct AppTests {
    @Test func helloCounts() {
        let h = phone(HelloView())
        for expected in ["Tapped 1 time", "Tapped 2 times"] {
            #expect(h.tap(h.element(identifier: "tapButton")))
            #expect(h.element(identifier: "count")?.label == expected)
        }
    }
    @Test func todoAddInSheet() {
        let h = phone(TodoView())
        #expect(h.element(identifier: "remaining")?.label == "2 left")
        h.tap(h.element(label: "Add"))
        #expect(h.element(label: "Save")?.enabled == false)
        #expect(h.type("Call mum"))
        #expect(h.element(identifier: "newTask")?.value == "Call mum")
        h.tap(h.element(label: "Save"))
        #expect(h.element(label: "Save") == nil)
        #expect(h.element(identifier: "remaining")?.label == "3 left")
        #expect(h.element(label: "Call mum") != nil)
    }
    @Test func todoEditInPushedScreen() {
        let h = phone(TodoView())
        #expect(h.tap(h.element(label: "Buy milk")))
        #expect(h.element(identifier: "titleField")?.value == "Buy milk")
        h.tap(h.element(identifier: "titleField"))
        h.type("!")
        let toggle = h.element(identifier: "doneToggle")!
        #expect(toggle.value == "0")
        h.tap(at: CGPoint(x: toggle.frame[0] + toggle.frame[2] - 10, y: toggle.frame[1] + toggle.frame[3] / 2))
        #expect(h.element(identifier: "doneToggle")?.value == "1")
        #expect(h.tap(h.element(label: "To do")))
        #expect(h.element(identifier: "remaining")?.label == "1 left")
        #expect(h.element(identifier: "done-1") != nil || h.labels.contains { $0.contains("Buy milk!") })
    }
    @Test func todoDeleteAndClear() {
        let h = phone(TodoView())
        let row = h.element(label: "Walk the dog")!.frame
        #expect(h.swipeToDelete(at: CGPoint(x: row[0] + 5, y: row[1] + 5)))
        #expect(h.element(identifier: "remaining")?.label == "1 left")
        h.tap(h.element(label: "Clear all"))
        #expect(h.element(label: "Clear all tasks?") != nil)
        h.tap(h.element(label: "Clear"))
        #expect(h.element(label: "Clear all tasks?") == nil)
        #expect(h.element(identifier: "remaining")?.label == "0 left")
    }
    @Test func settingsControls() {
        let h = phone(SettingsView())
        #expect(h.element(identifier: "name")?.value == "Ada")
        let volume = h.element(identifier: "volume")!.frame
        h.tap(at: CGPoint(x: volume[0] + volume[2] * 0.75, y: volume[1] + volume[3] / 2))
        #expect(h.element(identifier: "volume")?.value == "75%")
        h.tap(h.control(label: "Increment"))
        #expect(h.element(label: "Guests: 3") != nil)
        h.tap(h.element(label: "Large"))
        let dark = h.element(identifier: "dark")!.frame
        h.tap(at: CGPoint(x: dark[0] + dark[2] - 10, y: dark[1] + dark[3] / 2))
        h.tap(h.element(label: "Profile"))
        #expect(h.element(identifier: "scheme")?.label == "Dark")
        #expect(h.element(label: "3 guests") != nil)
        #expect(abs(h.element(identifier: "bar")!.frame[2] - (402 - 72) * 0.75) < 0.01)
    }
    /// Apps reuse a row that is a button as the label of a link.
    @Test func linksAroundButtonsInLists() {
        final class Count { var taps = 0 }
        let count = Count()
        let h = phone(NavigationStack {
            List {
                NavigationLink(destination: Text("inside")) { Button { count.taps += 1 } label: { Text("row").frame(maxWidth: .infinity).contentShape(Rectangle()) } }
                NavigationLink(destination: Text("wrong")) { Button { count.taps += 10 } label: { Text("own style").frame(maxWidth: .infinity).contentShape(Rectangle()) }.buttonStyle(.borderless) }
            }
        })
        h.tap(h.element(label: "own style"))
        #expect(count.taps == 10 && !h.labels.contains("wrong"))
        h.tap(h.element(label: "row"))
        #expect(count.taps == 11 && h.labels.contains("inside"))
    }
    @Test func pushedScreensThatDeclareDestinations() {
        struct Folder: View {
            let depth: Int
            var body: some View {
                VStack { NavigationLink("open \(depth + 1)", value: depth + 1); Text("depth \(depth)") }
                    .navigationTitle("Folder \(depth)")
                    .navigationDestination(for: Int.self) { Folder(depth: $0) }
                    .toolbar { Button("tool \(depth)") {} }
            }
        }
        let h = phone(NavigationStack { Folder(depth: 0) })
        h.tap(h.element(label: "open 1"))
        h.tap(h.element(label: "open 2"))
        #expect(h.labels.contains("depth 2") && h.labels.contains("tool 2") && h.labels.contains("Folder 1"))
        h.tap(h.element(label: "Folder 1"))
        h.tap(h.element(label: "Folder 0"))
        #expect(h.labels.contains("depth 0") && !h.labels.contains("depth 1"))
        #expect(h.unsettledUpdates == 0)
    }
}

@MainActor @Suite struct ControlTests {
    @Test func tabViewFillsTheScreen() {
        let h = phone(TabView {
            Tab("One", systemImage: "star") { NavigationStack { ScrollView { Text("first") }.navigationTitle("T") } }
            Tab("Two", systemImage: "heart") { Text("second") }.badge(3)
        })
        #expect(h.element(label: "Two")!.frame[1] > 780)
        #expect(h.element(label: "Two")?.value == "3")
        h.tap(h.element(label: "Two"))
        #expect(h.labels.contains("second") && !h.labels.contains("first"))
    }
    @Test func tallPagesLeaveTheTabBarInPlace() {
        let h = phone(TabView {
            Tab("One", systemImage: "star") { Color.red.frame(height: 2000) }
            Tab("Two", systemImage: "heart") { Text("second") }
        })
        let f = h.element(label: "Two")!.frame
        #expect(f[1] > 780 && f[1] + f[3] <= 874)
    }
    @Test func tabBarReturnsAfterPop() {
        let h = phone(TabView {
            Tab("One", systemImage: "star") { NavigationStack { NavigationLink("open") { Text("inside").toolbarVisibility(.hidden, for: .tabBar) }.navigationTitle("T") } }
        })
        h.tap(h.element(label: "open"))
        #expect(h.element(label: "One") == nil)
        h.tap(h.element(label: "T"))
        #expect(h.element(label: "One") != nil)
    }
    @Test func swipeActionsRunTheFirstButton() {
        struct V: View { @State var n = 0; var body: some View { List { Text("row \(n)").swipeActions { Button("Add") { n += 1 }; Button("Other") { n = 9 } } } } }
        let h = phone(V())
        let f = h.element(label: "row 0")!.frame
        #expect(h.swipeToDelete(at: CGPoint(x: f[0] + f[2] / 2, y: f[1] + f[3] / 2)))
        #expect(h.labels == ["row 1"])
    }
    @Test func searchFilters() {
        struct V: View {
            @State var q = ""
            var body: some View { NavigationStack { List(["apple", "pear"].filter { q.isEmpty || $0.lowercased().contains(q.lowercased()) }, id: \.self) { Text($0) }.navigationTitle("F").searchable(text: $q) } }
        }
        let h = phone(V())
        #expect(h.tap(h.control(label: "Search")))
        #expect(h.type("pe"))
        #expect(h.labels.contains("pear") && !h.labels.contains("apple"))
        // Without a key press, the Search key follows the text too.
        #expect(h.editing.hasText.current && h.tap(h.element(label: "Clear text")) && h.labels.contains("apple"))
        #expect(!h.editing.hasText.current)
    }
    @Test func searchTokens() {
        struct Kind: Identifiable { let id: String }
        struct V: View {
            @State var q = ""
            @State var chosen: [Kind] = []
            @State var all = [Kind(id: "Red"), Kind(id: "Blue")]
            var body: some View {
                NavigationStack { Text("chosen: \(chosen.map(\.id).joined())").navigationTitle("F").toolbar {}
                    .searchable(text: $q, tokens: $chosen, suggestedTokens: $all, isPresented: .constant(false)) { Text($0.id) } }
            }
        }
        let h = phone(V())
        #expect(!h.labels.contains("Red"))
        h.tap(h.control(label: "Search"))
        #expect(h.labels.contains("Red") && h.labels.contains("Blue"))
        h.tap(h.control(label: "Blue"))
        #expect(h.labels.contains("chosen: Blue") && h.labels.contains("Red"))
        h.tap(h.element(label: "Clear text"))
        #expect(h.labels.contains("chosen: "))
    }
    @Test func suggestionsCompleteToTokens() {
        struct Kind: Identifiable { let id: String }
        struct V: View {
            @State var q = ""
            @State var chosen: [Kind] = []
            var body: some View {
                NavigationStack { Text("chosen: \(chosen.map(\.id).joined())").navigationTitle("F").toolbar {}
                    .searchable(text: $q, tokens: $chosen) { Text($0.id) }
                    .searchSuggestions { Text("Blue one").searchCompletion(Kind(id: "Blue")); Text("Red text").searchCompletion("red") } }
            }
        }
        let h = phone(V())
        h.tap(h.control(label: "Search")); h.type("bl")
        h.tap(h.control(label: "Blue one"))
        #expect(h.labels.contains("chosen: Blue") && !h.editing.hasText.current)
        h.tap(h.control(label: "Blue one"))
        #expect(h.labels.contains("chosen: Blue"))
        h.tap(h.control(label: "Red text"))
        #expect(h.editing.hasText.current && !h.labels.contains("Red text"))
    }
    @Test func searchingReplacesTheTitleUntilCancel() {
        struct V: View { @State var q = ""; var body: some View { NavigationStack { List { Text(q.isEmpty ? "all" : q) }.navigationTitle("F").searchable(text: $q) } } }
        let h = phone(V())
        h.tap(h.control(label: "Search")); h.type("one two")
        #expect(h.labels.contains("One two") && !h.labels.contains("F"))
        h.tap(h.element(label: "Cancel"))
        #expect(h.labels.contains("all") && h.labels.contains("F"))
    }
    @Test func largeTitleCollapsesAndHeadersPin() {
        let h = phone(NavigationStack {
            List { ForEach(0..<4) { s in Section("s\(s)") { ForEach(0..<8) { Text("\(s)-\($0)") } } } }.listStyle(.plain).navigationTitle("T")
        })
        let title = h.element(label: "T")!.frame, top = h.element(label: "s0")!.frame
        h.scroll(at: CGPoint(x: 100, y: 400), by: CGSize(width: 0, height: -200))
        #expect(h.element(label: "T")!.frame[3] < title[3])
        let first = h.element(label: "s0")!.frame, row = h.element(label: "0-7")!.frame
        #expect(first[1] < top[1] && first[1] > 0)
        h.scroll(at: CGPoint(x: 100, y: 400), by: CGSize(width: 0, height: -20))
        // The row moves on and the header stays.
        #expect(h.element(label: "s0")!.frame == first && h.element(label: "0-7")!.frame[1] == row[1] - 20)
    }
    @Test func rowTapLeavesSteppersAlone() {
        struct V: View { @State var n = 5; var body: some View { List { Stepper("n \(n)", value: $n) } } }
        let h = phone(V())
        h.tap(h.element(label: "n 5"))
        #expect(h.labels.contains("n 5"))
    }
    @Test func flicksSnapToTheNextTarget() {
        let h = phone(ScrollView(.horizontal) {
            LazyHStack(spacing: 10) { ForEach(0..<6) { Text("c\($0)").frame(width: 200, height: 50) } }.scrollTargetLayout()
        }.scrollTargetBehavior(.viewAligned))
        let before = h.element(label: "c1")!.frame, y = before[1] + 5
        h.scroll(at: CGPoint(x: 200, y: y), by: CGSize(width: -300, height: 0), isFlick: true)
        #expect(abs(before[0] - h.element(label: "c1")!.frame[0] - 210) < 0.5)
    }
    @Test func toggleActivatesItsSwitch() {
        struct V: View { @State var on = false; var body: some View { Form { Toggle("Wi-Fi", isOn: $on) } } }
        let h = phone(V())
        h.tap(h.element(label: "Wi-Fi"))
        #expect(h.element(label: "Wi-Fi")?.value == "1")
    }
}
