import Foundation
@testable @_spi(Host) import SwiftUI
import Testing

private struct TwoColors: AttributedTextValueConstraint {
    typealias Scope = AttributeScopes.SwiftUIAttributes
    typealias AttributeKey = AttributeScopes.SwiftUIAttributes.ForegroundColorAttribute
    func constrain(_ container: inout Attributes) { if container.foregroundColor != nil, container.foregroundColor != .red { container.foregroundColor = .blue } }
}
private struct Rules: AttributedTextFormattingDefinition {
    typealias Scope = AttributeScopes.SwiftUIAttributes
    var body: some AttributedTextFormattingDefinition<Scope> {
        TwoColors()
        ValueConstraint(for: \.underlineStyle, values: [nil], default: nil)
    }
}
private func text(_ color: Color, _ string: String) -> AttributedString {
    var text = AttributedString(string)
    text.foregroundColor = color
    text.underlineStyle = .single
    return text
}
@MainActor private func panes(_ node: RenderNode) -> [GlassDrawing] {
    let node = node.collectingGlass()
    var own: [GlassDrawing] = []
    if case .glass(let drawing) = node.content { own = [drawing] }
    return own + node.children.flatMap(panes)
}

@MainActor @Suite struct NewerNameTests {
    @Test func rulesLimitTheAttributesOfTexts() {
        let rules = TextRules { Rules()._constrain(&$0) }
        let result = rules.constrain(text(.red, "a") + text(.green, "b") + AttributedString("c"))
        #expect(result.runs.map(\.foregroundColor) == [.red, .blue, nil])
        #expect(result.runs.allSatisfy { $0.underlineStyle == nil })
        #expect(String(result.characters) == "abc")
    }
    @Test func rulesReachTheScreen() {
        func colors(_ view: some View) -> [Paint] {
            func texts(_ node: RenderNode) -> [ResolvedText.Run] {
                let below = node.children.flatMap(texts)
                if case .text(let text) = node.content { return text.runs + below }
                return below
            }
            return texts(host(300, 100, view).render()).map(\.paint)
        }
        let green = Text(text(.green, "word")), blue = Text(text(.blue, "word"))
        #expect(colors(green.attributedTextFormattingDefinition(Rules())) == colors(blue))
        #expect(colors(green) != colors(blue))
    }
    @Test func linesAreCutByShapes() {
        let line = Path { $0.move(to: .zero); $0.addLine(to: CGPoint(x: 100, y: 0)) }
        let box = Path(CGRect(x: 20, y: -10, width: 30, height: 20))
        let inside = line.lineIntersection(box).boundingRect, outside = line.lineSubtraction(box)
        #expect(abs(inside.minX - 20) < 0.01 && abs(inside.maxX - 50) < 0.01)
        var moves = 0
        outside.forEach { if case .move = $0 { moves += 1 } }
        #expect(moves == 2 && outside.boundingRect.width == 100)
        // A circle that lies inside keeps its whole line, in one piece.
        let circle = Path(ellipseIn: CGRect(x: 30, y: -5, width: 10, height: 10)).lineIntersection(box)
        moves = 0
        circle.forEach { if case .move = $0 { moves += 1 } }
        #expect(moves == 1 && abs(circle.boundingRect.width - 10) < 0.1)
    }
    @Test func glassOfAUnionIsOneShape() {
        struct Page: View {
            @Namespace private var space
            var body: some View {
                GlassEffectContainer(spacing: 5) {
                    HStack(spacing: 30) {
                        Color.clear.frame(width: 50, height: 50).glassEffect().glassEffectUnion(id: "a", namespace: space)
                        Color.clear.frame(width: 50, height: 50).glassEffect().glassEffectUnion(id: "a", namespace: space)
                        Color.clear.frame(width: 50, height: 50).glassEffect()
                    }
                }
            }
        }
        let shapes = panes(phone(Page(), ios: 27).render()).flatMap(\.shapes)
        #expect(shapes.map(\.rect.width).sorted() == [50, 130])
    }
    @Test func modifiersSetWhatAppsRead() {
        struct Reader: View {
            @Environment(\.verticalScrollIndicatorVisibility) private var vertical
            @Environment(\.horizontalScrollIndicatorVisibility) private var horizontal
            @Environment(\.menuIndicatorVisibility) private var menu
            @Environment(\.isFocusEffectEnabled) private var focus
            var body: some View { Text(verbatim: "\(vertical == .hidden) \(horizontal == .hidden) \(menu == .hidden) \(focus)") }
        }
        let shown = host(400, 100, Reader().scrollIndicators(.hidden, axes: .vertical).menuIndicator(.hidden).focusEffectDisabled())
        #expect(shown.labels.contains("true false true false"))
    }
    @Test func viewsTurnAroundWithTheWriting() {
        func scale(_ direction: LayoutDirection) -> Data { Data("\(host(100, 100, Box("arrow", 20, 20).layoutDirectionBehavior(.mirrors).environment(\.layoutDirection, direction)).render())".utf8) }
        #expect(scale(.leftToRight) != scale(.rightToLeft))
    }
    @Test func steppersTellWhenTheyAreEdited() {
        final class Log { var edits: [Bool] = [] }
        struct Page: View {
            let log: Log
            @State var value = 0.0
            var body: some View { Stepper(value: $value, step: 2, onEditingChanged: { log.edits.append($0) }) { Text("Value \(Int(value))") }.foregroundStyle(.quinary) }
        }
        let log = Log(), host = phone(Page(log: log))
        host.tap(host.control(label: "Increment"))
        #expect(log.edits == [true, false] && host.labels.contains { $0.contains("Value 2") })
    }
    /// Buttons and message of an alert are made right away, so closures handed on needn't escape.
    @Test func alertsTakeClosuresThatStayInside() {
        func wrapped(_ shown: Binding<Bool>, @ViewBuilder _ actions: () -> some View, @ViewBuilder _ message: (Int) -> some View) -> some View {
            Text("Page").alert("Title", isPresented: shown, presenting: 3) { _ in actions() } message: { message($0) }
        }
        let host = phone(wrapped(.constant(true), { Button("Fine") {} }, { Text("Number \($0)") }))
        host.advance(to: 1)
        #expect(host.labels.contains("Number 3") && host.control(label: "Fine") != nil)
    }
    @Test func linksThatScrollInARowHaveNoArrow() {
        let host = phone(NavigationStack { List {
            ScrollView(.horizontal) { HStack { NavigationLink("Lake") { Text("There") } } }
            NavigationLink("Row") { Text("There") }
        } })
        #expect((host.control(label: "Lake")?.frame[2] ?? 999) < 60 && (host.control(label: "Row")?.frame[2] ?? 0) > 200)
    }
    @Test func anglesCanBeSaved() throws {
        let angle = Angle.degrees(30)
        #expect(try JSONDecoder().decode([Angle].self, from: JSONEncoder().encode([angle])) == [angle])
    }
}
