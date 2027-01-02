import Foundation
@_spi(Host) @testable import SwiftUI
import Testing

@MainActor @Suite struct BarToggleTests {
    private struct Page: View {
        @State private var isOn = false
        var body: some View {
            NavigationStack {
                Text("on \(isOn ? "yes" : "no")")
                    .toolbar { ToolbarItem(placement: .topBarTrailing) { Toggle(isOn: $isOn) { Label("Filter", systemImage: "star") } } }
            }
        }
    }
    @Test(arguments: [18, 27]) func aSwitchInABarIsAButton(ios: Int) {
        let h = phone(Page(), ios: ios)
        let off = h.element(label: "Filter")
        #expect((off?.frame[2] ?? 100) < 48)
        h.tap(h.element(label: "Filter"))
        #expect(h.labels.contains("on yes"))
        #expect(h.element(label: "Filter")?.value == "1")
        #expect((h.element(label: "Filter")?.frame[2] ?? 100) < 48)
    }
    /// Measured on iOS 27.2, page bar-stack of test app 14 with `-stack top`: 16 points to the edge of the glass, 32 between two texts.
    @Test func buttonsInAStackInTheTopBarKeepTheirDistance() {
        let h = phone(NavigationStack { Text("Page").toolbar { ToolbarItem(placement: .topBarLeading) { HStack { Button("Today") {}; Button("Inbox") {} } } } }, ios: 27)
        let today = h.element(label: "Today")!.frame, inbox = h.element(label: "Inbox")!.frame
        #expect(abs(today[0] - 20) < 0.5 && abs(inbox[0] - today[0] - today[2] - 8) < 0.5)
        #expect(abs(today[2] - 71) < 3)
    }
    private struct Deep: View {
        @State private var path = [1]
        var body: some View {
            NavigationStack(path: $path) {
                Text("root").navigationTitle("Notebooks")
                    .navigationDestination(for: Int.self) { _ in
                        List { Text("a") }.navigationTitle("Field observations").navigationBarTitleDisplayMode(.inline)
                            .toolbar {
                                ToolbarItem(placement: .topBarTrailing) { EditButton() }
                                ToolbarItem(placement: .topBarTrailing) { Button("Add", systemImage: "plus") {} }
                            }
                    }
            }
        }
    }
    @Test func doneStaysOnOneLine() {
        let h = phone(Deep(), ios: 18)
        let edit = h.element(label: "Edit")?.frame ?? []
        h.tap(h.element(label: "Edit"))
        h.advance(to: 5)
        let done = h.element(label: "Done")?.frame ?? []
        print("EDIT", edit, "DONE", done, h.element(label: "Field observations")?.frame ?? [])
        #expect(!done.isEmpty && done[3] == edit[3])
    }
    private struct Cover: View {
        @State private var isShown = false
        var body: some View { Button("Open") { isShown = true }.fullScreenCover(isPresented: $isShown) { Text("cover").statusBarHidden() } }
    }
    @Test func aCoverHidesTheStatusBar() {
        let h = phone(Cover(), ios: 18)
        #expect(!h.statusBar.isHidden)
        h.tap(h.element(label: "Open"))
        h.advance(to: 5)
        #expect(h.statusBar.isHidden)
    }
}
