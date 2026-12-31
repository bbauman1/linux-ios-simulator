@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

@MainActor struct TapPlaceTests {
    @Test func tapsSayWhereTheyWere() {
        var local = CGPoint.zero, global = CGPoint.zero
        let h = host(200, 200, VStack(spacing: 0) {
            Color.red.frame(width: 100, height: 50).onTapGesture { local = $0 }
            Color.blue.frame(width: 100, height: 50).gesture(SpatialTapGesture(coordinateSpace: .global).onEnded { global = $0.location })
        })
        _ = h.render()
        for p in [CGPoint(x: 60, y: 70), CGPoint(x: 80, y: 120)] { h.touchBegan(at: p, time: 1); h.touchEnded(at: p, time: 1.05) }
        #expect(local == CGPoint(x: 10, y: 20) && global == CGPoint(x: 80, y: 120))
    }
    @Test func placesCountFromANamedSpace() {
        var tap = CGPoint.zero, drag = CGPoint.zero
        let h = host(200, 200, VStack(spacing: 0) {
            Color.red.frame(width: 100, height: 50)
            Color.blue.frame(width: 100, height: 50).gesture(DragGesture(coordinateSpace: .named("stack")).onChanged { drag = $0.location })
            Color.green.frame(width: 100, height: 50).onTapGesture(coordinateSpace: .named("stack")) { tap = $0 }
        }.coordinateSpace(.named("stack")))
        _ = h.render()
        h.touchBegan(at: CGPoint(x: 60, y: 140), time: 1); h.touchEnded(at: CGPoint(x: 60, y: 140), time: 1.05)
        #expect(tap == CGPoint(x: 10, y: 115))
        h.touchBegan(at: CGPoint(x: 60, y: 90), time: 2); h.touchMoved(at: CGPoint(x: 60, y: 110), time: 2.1); h.touchMoved(at: CGPoint(x: 80, y: 110), time: 2.2)
        #expect(drag == CGPoint(x: 30, y: 85))
        h.touchEnded(at: CGPoint(x: 80, y: 110), time: 2.3)
    }
    @Test func placesCountFromTheScrollView() {
        var seen: [CGFloat] = []
        let h = host(200, 200, VStack(spacing: 0) {
            Color.red.frame(height: 40)
            ScrollView {
                ScrollView(.horizontal) {
                    GeometryReader { g in
                        let _ = seen = [g.frame(in: .scrollView).minY, g.frame(in: .scrollView(axis: .vertical)).minY, g.frame(in: .scrollView(axis: .horizontal)).minX, g.frame(in: .global).minY]
                        Color.blue
                    }.frame(width: 400, height: 50)
                }.padding(.top, 10)
                Color.green.frame(height: 500)
            }
        })
        _ = h.render()
        #expect(seen == [0, 10, 0, 50])
        h.scroll(at: CGPoint(x: 100, y: 150), by: CGSize(width: 0, height: -30)); _ = h.render()
        #expect(seen == [0, -20, 0, 20])
    }
    @Test func webAddressesInTextAreLinks() {
        func links(_ key: LocalizedStringKey) -> [String] { Text(key).resolve(in: EnvironmentValues()).links.map(\.url.absoluteString) }
        #expect(links("Such as https://mcp.example.com/mcp. Or (www.example.com/a_(b)), not xhttps://a.example or https://") == ["https://mcp.example.com/mcp", "http://www.example.com/a_(b)"])
        #expect(Text("At https://a.example.").resolve(in: EnvironmentValues()).string == "At https://a.example.")
        #expect(links("\("https://a.example")").isEmpty && Text(verbatim: "https://a.example").resolve(in: EnvironmentValues()).links.isEmpty)
        var placeholder = EnvironmentValues()
        placeholder.isPlaceholder = true
        #expect(Text("https://a.example/").resolve(in: placeholder).links.isEmpty)
    }
    // Markdown is read by the frameworks beside this package.
    #if canImport(FoundationAdditions)
    @Test func linksInTextOpen() {
        var opened: [URL] = []
        let h = host(300, 100, Text("See [the docs](https://a.example/docs) or [help](app:help)").environment(\.openURL, OpenURLAction { opened.append($0); return .handled }))
        func links(_ node: RenderNode, _ origin: CGPoint) -> [CGRect] {
            let place = CGPoint(x: origin.x + node.frame.minX, y: origin.y + node.frame.minY)
            return (node.interaction == nil ? [] : [CGRect(origin: place, size: node.frame.size)]) + node.children.flatMap { links($0, place) }
        }
        let found = links(h.render(), .zero)
        #expect(found.count == 2)
        guard found.count == 2 else { return }
        for box in found { let p = CGPoint(x: box.midX, y: box.midY); h.touchBegan(at: p, time: 1); h.touchEnded(at: p, time: 1.05) }
        h.touchBegan(at: CGPoint(x: found[0].minX - 15, y: found[0].midY), time: 2); h.touchEnded(at: CGPoint(x: found[0].minX - 15, y: found[0].midY), time: 2.05)
        #expect(opened.map(\.absoluteString) == ["https://a.example/docs", "app:help"])
        // A literal is text to look up, and not an attributed string, which can be written as a literal too.
        if case .localized = Text("plain").storage {} else { Issue.record("a literal is not looked up") }
    }
    #endif
    @Test func textsCanBeReadOutDifferently() {
        let text = Text("a ") + Text("👋🏽").accessibilityLabel("wave") + Text(" b")
        let resolved = text.resolve(in: EnvironmentValues())
        #expect(resolved.spoken == "a wave b" && resolved.string == "a 👋🏽 b")
    }
    @Test func backgroundsTakeTheStyleThatIsSet() {
        var env = EnvironmentValues()
        let plain = BackgroundStyle().paint(in: env)
        env.backgroundStyle = AnyShapeStyle(Color.red)
        #expect(BackgroundStyle().paint(in: env) == AnyShapeStyle(Color.red).paint(in: env) && plain != AnyShapeStyle(Color.red).paint(in: env))
    }
}
