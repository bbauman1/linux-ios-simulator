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
        h.tap(h.element(label: "Increment"))
        #expect(h.element(label: "Guests: 3") != nil)
        h.tap(h.element(label: "Large"))
        let dark = h.element(identifier: "dark")!.frame
        h.tap(at: CGPoint(x: dark[0] + dark[2] - 10, y: dark[1] + dark[3] / 2))
        h.tap(h.element(label: "Profile"))
        #expect(h.element(identifier: "scheme")?.label == "Dark")
        #expect(h.element(label: "3 guests") != nil)
        #expect(abs(h.element(identifier: "bar")!.frame[2] - (402 - 72) * 0.75) < 0.01)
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
