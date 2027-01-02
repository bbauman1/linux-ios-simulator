import Testing
import Foundation
@_spi(Host) @testable import SwiftUI
#if canImport(CoreTransferable)
import CoreTransferable
import UniformTypeIdentifiers
#endif

@MainActor struct ShareSheetTests {
    @Test func linksInMenusOpenTheShareSheet() {
        let h = phone(VStack { Menu("More") { ShareLink("Send", item: "hello") }; ShareLink("Direct", item: "there").buttonStyle(.borderedProminent) }.tint(.orange))
        h.tap(h.element(label: "More")); h.advance(to: 2)
        h.tap(h.element(label: "Send")); h.advance(to: 4)
        #expect(h.labels.contains("hello") && h.element(label: "Copy") != nil && h.element(label: "Direct")?.covered == true)
        h.tap(h.element(label: "Close")); h.advance(to: 6)
        #expect(!h.labels.contains("hello") && h.labels.contains("Direct"))
        h.tap(h.element(label: "Direct")); h.advance(to: 8)
        #expect(h.labels.contains("there") && (h.element(label: "Close")?.frame[2] ?? 99) < 40)
        h.tap(h.element(label: "Copy")); h.advance(to: 10)
        #expect(!h.labels.contains("there"))
    }
    @Test func onAnIPadItIsAPopoverAtTheLink() {
        for inMenu in [false, true] {
            var environment = EnvironmentValues()
            (environment.horizontalSizeClass, environment.verticalSizeClass) = (.regular, .regular)
            let h = ViewHost(size: CGSize(width: 834, height: 1210), environment: environment, rootView: VStack { if inMenu { Menu("Direct") { ShareLink("Send", item: "there") } } else { ShareLink("Direct", item: "there") }; Spacer() })
            h.update(); h.tap(h.element(label: "Direct")); h.advance(to: 2)
            if inMenu { h.tap(h.element(label: "Send")); h.advance(to: 4) }
            let copy = h.element(label: "Copy")?.frame ?? [0, 0, 0, 0]
            #expect(h.labels.contains("there") && copy[2] < 375 && copy[1] < 300 && h.element(label: "Close") == nil, "\(copy)")
            h.tap(h.element(label: "dismiss popup")); h.advance(to: 6)
            #expect(!h.labels.contains("there"))
        }
    }
    /// The arrow too, so the shape is higher than the content.
    @Test(arguments: [18, 27]) func popoversHaveTheColorThatTheirContentAsksFor(version: Int) {
        var environment = EnvironmentValues()
        (environment.horizontalSizeClass, environment.verticalSizeClass, environment.systemVersion) = (.regular, .regular, version)
        let h = ViewHost(size: CGSize(width: 834, height: 1210), environment: environment, rootView: Text("Page").popover(isPresented: .constant(true)) { Color.clear.frame(width: 200, height: 100).presentationBackground(Color(red: 1, green: 0, blue: 0)) })
        h.update(); h.advance(to: 2)
        var filled = CGRect.null, isGlass = false
        func walk(_ node: RenderNode) {
            if case .shape(let path, .color(let c), _) = node.content, c.red > 0.9, c.green < 0.1 { filled = path.boundingRect }
            if case .glass = node.content { isGlass = true }
            node.children.forEach(walk)
        }
        walk(h.render())
        #expect(filled.width + filled.height > 305 && !isGlass, "\(filled)")
    }
    @Test func linksInSheetsOpenTheShareSheet() {
        struct Page: View { @State var shows = true; var body: some View { Text("page").sheet(isPresented: $shows) { ShareLink("Send", item: "hello") } } }
        let h = phone(Page()); h.advance(to: 2)
        h.tap(h.element(label: "Send")); h.advance(to: 4)
        #expect(h.labels.contains("hello") && h.element(label: "page")?.covered == true && h.element(label: "Send")?.covered == true)
        h.tap(h.element(label: "Close")); h.advance(to: 6)
        #expect(h.element(label: "Send")?.covered == nil && !h.labels.contains("hello"))
    }
    @Test func aTapOnTheGrabberResizesASheet() {
        let h = phone(Text("page").sheet(isPresented: .constant(true)) { Text("in").presentationDetents([.height(190), .medium, .large]) })
        h.advance(to: 2)
        func top() -> Double { h.element(label: "Sheet Grabber")!.frame[1] }
        var tops = [top()]
        for i in 0..<3 { h.tap(h.element(label: "Sheet Grabber")); h.advance(to: 4 + Double(i) * 2); tops.append(top()) }
        #expect(tops[1] < tops[0] - 100 && tops[2] < tops[1] - 100 && abs(tops[3] - tops[0]) < 1, "\(tops)")
    }
    @Test func smallBarButtonsTakeTouchesInTheWholeBar() {
        struct Page: View {
            @State var count = 0
            var body: some View {
                NavigationStack {
                    Text("Count \(count)").toolbar { ToolbarItem { Button { count += 1 } label: { Color.red.frame(width: 24, height: 5) }.accessibilityLabel("small") } }
                }
            }
        }
        let h = phone(Page()), frame = h.element(label: "small")!.frame, middle = frame[1] + frame[3] / 2
        for (i, place) in [(0.0, 0.0), (0, 20), (-7, -20), (0, 24), (-20, 0)].enumerated() { h.tap(at: CGPoint(x: frame[0] + place.0 + 1, y: middle + place.1)); h.advance(to: Double(i) + 1) }
        #expect(frame[3] < 10 && h.labels.contains("Count 3"), "\(h.labels)")
        let menu = phone(NavigationStack { Text("x").toolbar { Menu { Button("One") {} } label: { Color.red.frame(width: 24, height: 5) }.accessibilityLabel("small") } })
        menu.tap(at: CGPoint(x: menu.element(label: "small")!.frame[0], y: menu.element(label: "small")!.frame[1] + 20)); menu.advance(to: 1)
        #expect(menu.labels.contains("One"))
    }
    @Test func usablePagesBehindASheetAreNotMarked() {
        let h = phone(Text("page").sheet(isPresented: .constant(true)) { Text("in").presentationDetents([.medium]).presentationBackgroundInteraction(.enabled) })
        h.advance(to: 2)
        #expect(h.element(label: "page")?.covered == nil && h.labels.contains("page") && h.labels.contains("in"))
    }
    @Test func aCardOnAnIPadIsPulledUpAndLetsTouchesThrough() {
        struct Page: View {
            @State var count = 0
            @State var detent = PresentationDetent.height(200)
            var body: some View {
                VStack { Button("Count \(count)") { count += 1 }; Spacer() }.sheet(isPresented: .constant(true)) {
                    Text("in").frame(maxHeight: .infinity, alignment: .top).presentationDetents([.height(200), .height(500)], selection: $detent).presentationBackgroundInteraction(.enabled(upThrough: .height(200)))
                }
            }
        }
        var environment = EnvironmentValues()
        (environment.horizontalSizeClass, environment.verticalSizeClass) = (.regular, .regular)
        let h = ViewHost(size: CGSize(width: 834, height: 1210), environment: environment, rootView: Page())
        h.update(); h.advance(to: 1)
        let button = CGPoint(x: 417, y: h.element(label: "Count 0")!.frame[1] + 5)
        #expect(h.element(label: "Count 0")?.covered == nil && !h.labels.contains("dismiss popup"))
        h.tap(at: button); h.advance(to: 2)
        #expect(h.labels.contains("Count 1"))
        func top() -> Double { h.element(label: "in")!.frame[1] }
        let low = top()
        h.touchBegan(at: CGPoint(x: 417, y: low + 60), time: 3)
        for i in 1...10 { h.touchMoved(at: CGPoint(x: 417, y: low + 60 - Double(i) * 20), time: 3 + Double(i) * 0.05); h.advance(to: 3 + Double(i) * 0.05) }
        #expect(top() < low - 150, "\(low) \(top())")
        h.touchEnded(at: CGPoint(x: 417, y: low - 140), time: 3.6); h.advance(to: 5)
        #expect(abs(low - top() - 300) < 1, "\(low) \(top())")
        h.tap(at: button); h.advance(to: 6)
        #expect(!h.labels.contains("Count 2"))
    }
    #if canImport(CoreTransferable)
    private struct Paper: Transferable {
        static var transferRepresentation: some TransferRepresentation { DataRepresentation(exportedContentType: .pdf) { _ in Data(repeating: 65, count: 5000) }.suggestedFileName("Plan.pdf") }
    }
    @Test func filesCanBeSaved() async throws {
        let h = phone(ShareLink("Send", item: Paper(), preview: SharePreview("The plan")))
        h.tap(h.element(label: "Send")); h.advance(to: 2)
        for _ in 0..<200 where h.element(label: "Save to Files") == nil { try await Task.sleep(for: .milliseconds(10)); h.render() }
        #expect(h.labels.contains("The plan") && h.labels.contains { $0.hasPrefix("PDF Document · 5") }, "\(h.labels)")
        h.tap(h.element(label: "Save to Files")); h.advance(to: 4)
        #expect(h.labels.contains("On My iPhone") && h.labels.contains { $0.contains("Plan.pdf") }, "\(h.labels)")
        h.tap(h.element(label: "Save")); h.advance(to: 6)
        let saved = FileEntry.root.appendingPathComponent("Plan.pdf")
        #expect(FileManager.default.contents(atPath: saved.path)?.count == 5000)
        try? FileManager.default.removeItem(at: saved)
        #expect(!h.labels.contains("The plan"))
    }
    #endif
}
