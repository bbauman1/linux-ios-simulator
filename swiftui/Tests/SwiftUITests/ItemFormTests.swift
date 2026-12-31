import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

private struct Failure: LocalizedError, Equatable { var errorDescription: String? { "No connection" } }
private struct Person: Identifiable { let id = 1, name = "Ann" }
private struct Forms: View {
    @State var person: Person?
    @State var other: Person?
    @State var failure: Failure?
    @State var log = "nothing"
    var body: some View {
        VStack {
            Text("Did \(log)")
            Button("Ask") { person = Person() }
            Button("Choose") { other = Person() }
            Button("Fail") { failure = Failure() }
            Text(person == nil && other == nil && failure == nil ? "Closed" : "Open")
        }
        .alert("Delete?", item: $person) { p in Button("Delete \(p.name)") { log = "delete \(p.name)" } } message: { Text("\($0.name) goes away") }
        .confirmationDialog("Move?", item: $other, titleVisibility: .visible) { p in Button("Move \(p.name)") { log = "move \(p.name)" } }
        .alert(error: $failure) { Button("Again") { log = "again" } }
    }
}
@MainActor @Suite struct ItemFormTests {
    private final class Clock { var time = 0.0 }
    private let clock = Clock()
    private func press(_ h: ViewHost, _ label: String) throws { _ = h.tap(try #require(h.element(label: label))); clock.time += 2; h.advance(to: clock.time) }
    @Test func anItemOpensAnAlertAndClosingEmptiesIt() throws {
        let h = phone(Forms())
        try press(h, "Ask")
        #expect(h.labels.contains("Ann goes away"))
        #expect(h.labels.contains("Delete?"))
        try press(h, "Delete Ann")
        #expect(h.labels.contains("Did delete Ann"))
        #expect(h.labels.contains("Closed"))
    }
    @Test func dialogsAndErrors() throws {
        let h = phone(Forms())
        try press(h, "Choose"); try press(h, "Move Ann")
        #expect(h.labels.contains("Did move Ann"))
        #expect(h.labels.contains("Closed"))
        try press(h, "Fail")
        #expect(h.labels.contains("No connection"))
        try press(h, "Again")
        #expect(h.labels.contains("Did again"))
        #expect(h.labels.contains("Closed"))
    }
    @Test func pickersTellTagsOfOptionalsApart() {
        struct Choice: View {
            @State var picked: Int? = 1
            let loose: Bool
            var body: some View { Picker("Number", selection: $picked) { Text("One").tag(1, includeOptional: loose); Text("Two").tag(2) }.pickerStyle(.menu) }
        }
        func shown(_ loose: Bool) -> Bool { "\(phone(Choice(loose: loose)).accessibilityElements())".contains("One") }
        #expect(shown(true))
        #expect(!shown(false))
    }
    @Test func tasksWithNamesRun() async throws {
        final class Log { var ran: [String] = [] }
        let log = Log()
        let h = phone(Text("x").task(name: "load") { log.ran.append("load") }.task(id: 1, name: "one") { log.ran.append("one") })
        h.update()
        for _ in 0..<50 where log.ran.count < 2 { try await Task.sleep(for: .milliseconds(10)) }
        #expect(log.ran.sorted() == ["load", "one"])
    }
}
@MainActor @Suite struct GestureInputTests {
    private final class Log { var taps: [String] = [] }
    @Test func onlyFingersCount() {
        let log = Log()
        let h = host(300, 200, VStack(spacing: 0) {
            Color.red.frame(height: 100).contentShape(Rectangle()).onTapGesture(inputKinds: .pencil) { _ in log.taps.append("pencil") }
            Color.blue.frame(height: 100).gesture(TapGesture(inputKinds: [.directTouch, .pencil]).onEnded { log.taps.append("finger") }, name: "blue")
        })
        for (i, y) in [50.0, 150].enumerated() { h.touchBegan(at: CGPoint(x: 150, y: y), time: Double(i)); h.touchEnded(at: CGPoint(x: 150, y: y), time: Double(i) + 0.05) }
        #expect(log.taps == ["finger"])
    }
}
@MainActor @Suite struct AlignmentStrategyTests {
    private func alignment(_ text: String, _ chosen: TextAlignment, _ strategy: Text.AlignmentStrategy) -> TextAlignment {
        var env = EnvironmentValues(); env.multilineTextAlignment = chosen
        return strategy.alignment(env, [ResolvedText.Run(string: text, font: Font.body.resolve(in: env), paint: .color(Color.red.resolve(in: env)))])
    }
    @Test func hebrewStartsOnTheRight() {
        #expect(alignment("שלום", .leading, .writingDirectionBased) == .trailing)
        #expect(alignment("Hello", .leading, .writingDirectionBased) == .leading)
        #expect(alignment("שלום", .leading, .layoutBased) == .leading)
        #expect(alignment("שלום", .center, .writingDirectionBased) == .center)
    }
}
@MainActor @Suite struct SmallFormTests {
    private final class Log { var events: [String] = [] }
    @Test func rowActionsTellWhenTheyShow() throws {
        let log = Log()
        let h = ViewHost(size: CGSize(width: 390, height: 844), rootView: List {
            Text("Ann").swipeActions(edge: .trailing, allowsFullSwipe: false) { Button("Flag") {} } onPresentationChanged: { log.events.append($0 ? "shown" : "hidden") }
        })
        h.update()
        let y = try #require(h.element(label: "Ann")).frame[1] + 10
        func swipe(_ from: CGFloat, _ width: CGFloat, at time: Double) {
            h.touchBegan(at: CGPoint(x: from, y: y), time: time)
            for i in 1...10 { h.touchMoved(at: CGPoint(x: from + width * CGFloat(i) / 10, y: y), time: time + 0.02 * Double(i)) }
            h.touchMoved(at: CGPoint(x: from + width, y: y), time: time + 0.4)
            h.touchEnded(at: CGPoint(x: from + width, y: y), time: time + 0.5)
            h.advance(to: time + 1.5)
        }
        swipe(365, -120, at: 0)
        #expect(log.events == ["shown"])
        swipe(200, 150, at: 3)
        #expect(log.events == ["shown", "hidden"])
    }
    @Test func tokensCanBeChangedInTheField() throws {
        struct Token: Identifiable { let id: Int; var isOn = false }
        struct Shop: View {
            @State var text = ""
            @State var tokens = [Token(id: 1)]
            var body: some View {
                NavigationStack {
                    Text(tokens.first?.isOn == true ? "On" : "Off")
                        .searchable(text: $text, editableTokens: $tokens, placement: .navigationBarDrawer(displayMode: .always)) { token in Button("Switch") { token.wrappedValue.isOn.toggle() } }
                }
            }
        }
        let h = phone(Shop())
        #expect(h.labels.contains("Off"))
        _ = h.tap(try #require(h.element(label: "Switch")))
        #expect(h.labels.contains("On"))
    }
    @Test func aTransactionForOneValueLeavesOtherChangesAlone() throws {
        struct Two: View {
            @State var wide = false
            var body: some View {
                VStack {
                    Box("bar", wide ? 200 : 100, 20).transaction(value: wide) { $0.animation = .linear(duration: 1) }
                    Button("Wide") { wide = true }
                }
            }
        }
        let h = host(300, 200, Two()), animator = Animator()
        animator.update(h.render(at: 0), animation: nil, at: 0)
        #expect(!animator.isAnimating)
        #expect(h.frame("bar")?[2] == 100)
        _ = h.tap(try #require(h.element(label: "Wide")))
        animator.update(h.render(at: 0), animation: nil, at: 0)
        #expect(animator.isAnimating && animator.end == 1)
    }
}
