@testable @_spi(Host) import SwiftUI
import Combine
import Foundation
import Testing
#if canImport(CoreTransferable)
import UniformTypeIdentifiers
#endif

@MainActor @Suite(.serialized) struct WindowAndSelectionTests {
    private struct Counter: View {
        @Binding var value: Int
        var body: some View { Button("value \(value)") { value += 1 } }
    }
    @Test func aWindowForAValueStartsWithItsOwn() {
        final class Log { var made = 0 }
        let log = Log()
        let host = phone(windowView(of: WindowGroup(for: Int.self) { Counter(value: $0) } defaultValue: { log.made += 1; return 7 }))
        host.tap(host.element(label: "value 7"))
        host.render()
        host.tap(host.element(label: "value 8"))
        host.render()
        #expect(host.element(label: "value 9") != nil && log.made == 1)
    }
    private struct Sections<Content: View>: View {
        @ViewBuilder let content: Content
        var body: some View {
            ForEach(sections: content) { section in
                HStack { section.header; Group(subviews: section.actions) { all in Text(verbatim: "\(all.count) actions"); all } }
                section.content
            }
        }
    }
    @Test func containersFindTheActionsOfASection() {
        let host = phone(VStack { Sections {
            Section("Mail") { Text("a"); Text("b") }.sectionActions { Button("New") {}; Button("Sort") {} }
            Section("Plain") { Text("c") }
        } })
        #expect(host.labels.contains("2 actions") && host.labels.contains("New") && host.labels.contains("Sort") && host.labels.contains("0 actions"))
    }
    @Test func aSelectionTellsItsAttributes() {
        var text = AttributedString("red plain")
        let red = text.range(of: "red")!, plain = text.range(of: "plain")!
        text[red].foregroundColor = .red
        text[text.range(of: "re")!].kern = 2
        let all = AttributedTextSelection(range: text.startIndex..<text.endIndex).attributes(in: text)
        #expect(Array(all).count == 3 && Array(all[\.foregroundColor]) == [.red, nil])
        #expect(!AttributedTextSelection(range: plain).attributes(in: text)[\.foregroundColor].contains(.red))
        // Without a selection it is what new letters would get.
        #expect(Array(AttributedTextSelection(insertionPoint: red.upperBound).attributes(in: text)[\.foregroundColor]) == [.red])
    }
    private struct OnlyRed: AttributedTextFormattingDefinition {
        typealias Scope = AttributeScopes.SwiftUIAttributes
        var isStrict = true
        var body: some AttributedTextFormattingDefinition<AttributeScopes.SwiftUIAttributes> {
            if isStrict { AttributedTextFormatting.ValueConstraint(for: \.foregroundColor, values: [.red], default: .red) }
            if isStrict { AttributedTextFormatting.ValueConstraint(for: \.kern, values: [nil], default: nil) } else { AttributedTextFormatting.ValueConstraint(for: \.kern, values: [2], default: 2) }
        }
    }
    @Test func formattingDefinitionsCanBranch() {
        var strict = AttributeContainer(); strict.foregroundColor = .blue; strict.kern = 2
        var loose = strict
        OnlyRed()._constrain(&strict); OnlyRed(isStrict: false)._constrain(&loose)
        #expect(strict.foregroundColor == .red && strict.kern == nil && loose.foregroundColor == .blue && loose.kern == 2)
    }
    @Test func draggingASliderIsContinuous() {
        final class Log { var continuous: [Bool] = [] }
        let log = Log(), plain = Binding<Double>(get: { 0.2 }, set: { _, transaction in log.continuous.append(transaction.isContinuous) })
        let host = phone(Slider(value: plain).frame(width: 200, height: 40))
        let sides = host.accessibilityTree().children.first?.frame ?? [0, 0, 0, 0], frame = CGRect(x: sides[0], y: sides[1], width: sides[2], height: sides[3])
        host.touchBegan(at: CGPoint(x: frame.minX + 40, y: frame.midY), time: 0); host.touchMoved(at: CGPoint(x: frame.minX + 120, y: frame.midY), time: 0.1); host.touchEnded(at: CGPoint(x: frame.minX + 120, y: frame.midY), time: 0.2)
        #expect(!log.continuous.isEmpty && log.continuous.allSatisfy { $0 })
        plain.wrappedValue = 1
        #expect(log.continuous.last == false)
    }
    @Test func aQuietRendererTellsNobody() {
        let renderer = ImageRenderer(content: Text("a"))
        var count = 0
        let listener = renderer.objectWillChange.sink { count += 1 }
        renderer.scale = 2
        renderer.isObservationEnabled = false
        renderer.scale = 3
        #expect(count == 1)
        listener.cancel()
    }
    #if canImport(CoreTransferable)
    @Test func thePasteButtonGivesProviders() async throws {
        final class Log { var items: [NSItemProvider] = [] }
        let log = Log()
        let host = phone(VStack {
            Text("source").copyable(["hello"])
            PasteButton(supportedContentTypes: [.plainText]) { log.items = $0 }
            PasteButton(supportedContentTypes: [.png]) { _ in log.items = [] }
        })
        CopiedItems.write(["hello"])
        let buttons = host.accessibilityTree().children.filter { $0.label == "Paste" }
        try #require(buttons.count == 2)
        host.tap(buttons[0]); host.tap(buttons[1])
        #expect(log.items.count == 1 && log.items.first?.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) == true)
    }
    #endif
}
