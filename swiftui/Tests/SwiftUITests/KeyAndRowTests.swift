import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

@MainActor @Suite struct KeyAndRowTests {
    private final class Log { var events: [String] = [] }

    @Test func keysReachTheFocusedView() {
        let log = Log()
        struct V: View {
            let log: Log
            @FocusState var isFocused: Bool
            @State var text = ""
            @FocusState var isTyping: Bool
            var body: some View {
                VStack {
                    Text(isFocused ? "focused" : "idle").focusable().focused($isFocused)
                        .onKeyPress(.space) { log.events.append("space"); return .handled }
                        .onKeyPress(phases: .down) { log.events.append($0.characters); return .handled }
                    Button("Focus") { isFocused = true }
                    TextField("Name", text: $text).focused($isTyping).onKeyPress("x") { log.events.append("no x"); return .handled }
                    Button("Type") { isTyping = true }
                }
            }
        }
        let h = phone(V(log: log))
        #expect(!h.type("a"))
        h.element(label: "Focus").map { _ = h.tap($0) }
        #expect(h.labels.contains("focused") && h.type(" b"))
        #expect(log.events == ["space", "b"])
        h.element(label: "Type").map { _ = h.tap($0) }
        #expect(h.labels.contains("idle"))
        h.type("axb", capitalizes: false)
        #expect(log.events == ["space", "b", "no x"] && h.textBeforeCaret == "ab")
    }
    private struct Rows: View {
        let log: Log, isContainer: Bool
        var body: some View {
            let rows = ScrollView {
                LazyVStack {
                    ForEach(["Ann", "Bob"], id: \.self) { name in
                        Button(name) { log.events.append("open \(name)") }.frame(maxWidth: .infinity, minHeight: 60)
                            .swipeActions { Button("Trash", role: .destructive) { log.events.append("trash \(name)") } }
                            .swipeActions(edge: .leading) { Button("Read") { log.events.append("read \(name)") } }
                    }
                }
            }
            if isContainer { rows.swipeActionsContainer() } else { rows }
        }
    }
    private func drag(_ h: ViewHost, _ name: String, _ width: CGFloat, at time: Double) {
        guard let f = h.element(label: name)?.frame else { Issue.record("no \(name)"); return }
        let y = f[1] + f[3] / 2, x = 195.0
        h.touchBegan(at: CGPoint(x: x, y: y), time: time)
        for i in 1...10 { h.touchMoved(at: CGPoint(x: x + width * CGFloat(i) / 10, y: y), time: time + 0.03 * Double(i)) }
        h.touchMoved(at: CGPoint(x: x + width, y: y), time: time + 0.5)
        h.touchEnded(at: CGPoint(x: x + width, y: y), time: time + 0.6)
        h.advance(to: time + 1.2)
    }
    private func tap(_ h: ViewHost, _ name: String, at time: Double) {
        guard let f = h.element(label: name)?.frame else { Issue.record("no \(name)"); return }
        let p = CGPoint(x: f[0] + f[2] / 2, y: f[1] + f[3] / 2)
        h.touchBegan(at: p, time: time); h.touchEnded(at: p, time: time + 0.05); h.advance(to: time + 0.9)
    }
    @Test func rowsOutsideAListMoveAside() {
        let log = Log(), h = phone(Rows(log: log, isContainer: true))
        drag(h, "Ann", -100, at: 0)
        #expect(h.labels.contains("Trash"))
        drag(h, "Bob", 100, at: 2)
        #expect(h.labels.contains("Trash") == false)
        drag(h, "Bob", 100, at: 4)
        #expect(h.labels.contains("Read"))
        tap(h, "Read", at: 6)
        #expect(log.events == ["read Bob"] && !h.labels.contains("Read"))
        tap(h, "Ann", at: 8)
        #expect(log.events == ["read Bob", "open Ann"])
        let plain = phone(Rows(log: log, isContainer: false))
        drag(plain, "Ann", -100, at: 0)
        #expect(!plain.labels.contains("Trash"))
    }
    /// As in an app's own pictures of iOS 27: the title shares the row with the buttons, and the prominent tab has its own button at the end.
    @Test(arguments: [18, 27]) func largeTitlesInTheBar(ios: Int) throws {
        let h = phone(NavigationStack { Color.red.navigationTitle("Home").toolbarTitleDisplayMode(.inlineLarge).toolbar { Button("Add") {} } }, ios: ios)
        let title = try #require(h.element(label: "Home")?.frame), button = try #require(h.element(label: "Add")?.frame)
        #expect(title[0] < 20 && title[3] > 36 && abs(title[1] + title[3] / 2 - button[1] - button[3] / 2 - (ios == 18 ? 12 : 0)) < 2)
    }
    @Test func prominentTabs() throws {
        let h = phone(TabView {
            Tab("One", systemImage: "house") { Text("First") }
            Tab("Add", systemImage: "plus", role: .prominent) { Text("Added") }
            Tab("Two", systemImage: "bell") { Text("Second") }
        }, ios: 27)
        let add = try #require(h.element(label: "Add")?.frame), two = try #require(h.element(label: "Two")?.frame)
        #expect(add[0] > two[0] + two[2] && add[2] == 62)
        h.tap(try #require(h.element(label: "Add")))
        #expect(h.labels.contains("Added"))
    }
    @Test func newerToolbarNames() {
        struct V: View {
            var body: some View {
                NavigationStack {
                    Text("Body").navigationTitle("Title").navigationBarTitleDisplayMode(.inline).toolbar {
                        ToolbarTitleMenu { Button("Rename") {} }
                        DefaultToolbarItem(kind: .search, placement: .bottomBar)
                        ToolbarItem(placement: .primaryAction) { Button("Add") {} }.axisBehavior(.verticalPreferred)
                    }
                }
            }
        }
        let h = phone(V())
        #expect(h.labels.contains("Title, Actions Menu") && h.labels.contains("Add"))
        var t = Transaction()
        t.scrollContentOffsetAdjustmentBehavior = .disabled
        #expect(t.scrollContentOffsetAdjustmentBehavior != .automatic)
    }
}
