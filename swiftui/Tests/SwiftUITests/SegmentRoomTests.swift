import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct SegmentRoomTests {
    private struct Page: View {
        @State var choice = 0
        var body: some View {
            HStack {
                Picker("Size", selection: $choice) { Text("i").tag(0); Text("i").tag(1) }.pickerStyle(.segmented)
                Text("Beside")
            }
        }
    }
    /// A segmented picker takes all the room that its neighbors leave.
    @Test func segmentsLeaveOthersTheirRoom() throws {
        let h = phone(Page(), ios: 18), text = try #require(h.element(label: "Beside"))
        #expect(abs(text.frame[0] + text.frame[2] - 402) < 0.5)
    }
    @Test func narrowSegments() throws {
        for (version, widths) in [(18, 21.0...24.0), (27, 32.0...32.0)] {
            let h = phone(Picker("Size", selection: .constant(0)) { Text("i").tag(0); Text("j").tag(1) }.pickerStyle(.segmented).fixedSize(), ios: version)
            #expect(widths.contains(try #require(h.element(label: "j")).frame[2]))
        }
    }
    /// In the bar of iOS 27 a segmented picker is a piece of glass itself, 48 points high. A weight from outside doesn't change its titles.
    @Test func segmentsInABar() throws {
        struct Page: View {
            var body: some View {
                NavigationStack {
                    Text("Page").toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Picker("Source", selection: .constant(0)) { Text("Music").tag(0); Text("Videos").tag(1) }.pickerStyle(.segmented).fixedSize()
                        }.sharedBackgroundVisibility(.hidden)
                    }
                }
            }
        }
        #expect(abs(try #require(phone(Page(), ios: 27).element(label: "Videos")).frame[3] - 48) < 0.5)
        #expect(abs(try #require(phone(Page(), ios: 18).element(label: "Videos")).frame[3] - 32) < 1.5)
        func width(_ weight: Font.Weight?) throws -> Double {
            let picker = Picker("Source", selection: .constant(0)) { Text("Music").tag(0); Text("Videos").tag(1) }.pickerStyle(.segmented).fixedSize()
            return Double(try #require(phone(picker.fontWeight(weight), ios: 27).element(label: "Videos")).frame[2])
        }
        #expect(try width(.black) == width(nil))
    }
    /// The page below a full sheet keeps the window's color, although the window behind it turns black. Also while the sheet goes.
    @Test func pagesBelowSheetsKeepTheirColor() throws {
        struct Page: View {
            @State var isOpen = false
            var body: some View { Button("Open") { isOpen = true }.sheet(isPresented: $isOpen) { Button("Close") { isOpen = false } } }
        }
        let h = phone(Page(), ios: 18), animator = Animator()
        func commit(_ time: Double) { animator.update(h.render(at: time), animation: h.animation, at: time) }
        func card(_ node: RenderNode) -> RenderNode? { node.clip != nil && node.transforms.contains { if case .scale(let x, _, let anchor) = $0 { x < 0.999 && anchor == .top } else { false } } ? node : node.children.lazy.compactMap(card).first }
        func keepsColor(_ time: Double) throws {
            let back = try #require(card(animator.frame(at: time))?.children.first)
            guard case .shape(_, .color(let color), _) = back.content else { Issue.record("\(time) \(back.content)"); return }
            #expect(back.opacity > 0.99 && color.red == 1 && color.opacity == 1, "\(time) \(back.opacity)")
        }
        commit(0)
        h.tap(h.element(label: "Open")); commit(1)
        for time in [1.05, 1.2, 2] { try keepsColor(time) }
        h.tap(h.element(label: "Close")); commit(3)
        for time in [3.05, 3.2, 3.3] { try keepsColor(time) }
    }
    @Test(arguments: [18, 27]) func popoversOfTabsComeToRest(ios: Int) {
        struct Page: View {
            @State var isOpen = false
            @State var count = 0
            var body: some View {
                TabView {
                    Tab("One", systemImage: "circle") { Button("Open") { isOpen = true } }
                    Tab("Two", systemImage: "circle") { Text("2") }.popover(isPresented: $isOpen) { Button("Count \(count)") { count += 1 } }
                }
            }
        }
        let h = phone(Page(), ios: ios)
        h.tap(h.element(label: "Open")); h.advance(to: 2)
        #expect(h.labels.contains("Count 0") && h.unsettledUpdates == 0)
        // What is open still follows the state.
        h.tap(h.element(label: "Count 0")); h.advance(to: 3)
        #expect(h.labels.contains("Count 1") && h.unsettledUpdates == 0)
    }
}
