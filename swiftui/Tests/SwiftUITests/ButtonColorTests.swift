import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct ButtonColorTests {
    private func color(_ text: String, in node: RenderNode) -> Paint? {
        if case .text(let resolved) = node.content, resolved.string == text { return resolved.runs.first?.paint }
        for child in node.children { if let found = color(text, in: child) { return found } }
        return nil
    }
    private func red(_ paint: Paint?) -> Bool { if case .color(let c)? = paint { c.red > 0.9 && c.green < 0.4 && c.blue < 0.4 } else { false } }
    private func blue(_ paint: Paint?) -> Bool { if case .color(let c)? = paint { c.red < 0.2 && c.blue > 0.9 } else { false } }
    @Test func theAppsColorAroundAButtonWinsOverTheTint() {
        let h = phone(VStack {
            Button("own") {}.foregroundStyle(.red)
            Button("bordered") {}.buttonStyle(.bordered).foregroundColor(.red)
            Button("plain") {}
        })
        #expect(red(color("own", in: h.render())) && red(color("bordered", in: h.render())) && blue(color("plain", in: h.render())))
    }
    @Test func buttonsInHeadersKeepTheirTint() {
        let h = phone(List { Section { Text("row") } header: { HStack { Text("head"); Button("more") {} } } })
        #expect(blue(color("more", in: h.render()) ?? color("MORE", in: h.render())))
    }
}
