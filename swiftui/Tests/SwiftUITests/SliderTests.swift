import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

@MainActor struct SliderTests {
    /// A drag is one edit, however many steps it has.
    @Test func editingStartsAndEndsOnce() throws {
        final class Log { var edits: [Bool] = [], value = 0.0 }
        let log = Log()
        struct Page: View {
            let log: Log
            @State private var value = 0.0
            var body: some View { Slider(value: $value) { log.edits.append($0) }.frame(width: 300).onChange(of: value) { log.value = value } }
        }
        let h = phone(Page(log: log), ios: 18)
        let f = try #require(h.accessibilityElements().first { $0.role == "slider" }).frame
        let y = f[1] + f[3] / 2
        h.touchBegan(at: CGPoint(x: f[0] + 14, y: y), time: 1)
        for i in 1...10 { h.touchMoved(at: CGPoint(x: f[0] + 14 + Double(i) * 15, y: y), time: 1 + Double(i) * 0.016) }
        h.touchEnded(at: CGPoint(x: f[0] + 164, y: y), time: 1.2)
        for i in 1...30 { h.advance(to: 1.2 + Double(i) * 0.016) }
        #expect(log.edits == [true, false])
        #expect(log.value > 0.45 && log.value < 0.6)
    }
    @Test func ticksAndLimits() throws {
        var value = 0.2
        let binding = Binding(get: { value }, set: { value = $0 })
        let slider = Slider(value: binding, in: 0...1, neutralValue: 0.5, enabledBounds: 0.1...0.6) { Text("Level") } currentValueLabel: { Text("x") } ticks: {
            SliderTickContentForEach([0.0, 0.5], id: \.self) { value in SliderTick(value) { Text("t") } }
            SliderTick(1.0)
        }
        #expect(slider.ticks == [0, 0.5, 1] && slider.neutral == 0.5)
        slider.fraction.wrappedValue = 0.9
        #expect(value == 0.6)
        let stepped = Slider(value: binding, in: 0...1, step: 0.25) { Text("Level") } tick: { $0 == 0.5 ? nil : SliderTick($0) }
        #expect(stepped.ticks == [0, 0.25, 0.75, 1])
        #expect(Slider(value: binding, in: 0...1, neutralValue: 0.3) { Text("Level") }.neutral == 0.3)
    }
    @Test func labelsAtTheEndsAreOfTheSlidersType() {
        let ends: Slider<Text, Image> = Slider(value: .constant(0.5)) { Text("Level") } minimumValueLabel: { Image(systemName: "minus") } maximumValueLabel: { Image(systemName: "plus") }
        let plain: Slider<EmptyView, EmptyView> = Slider(value: .constant(0.5))
        func width(_ slider: some View) -> CGFloat { phone(slider.frame(width: 300)).accessibilityElements().first { $0.role == "slider" }?.frame[2] ?? 0 }
        #expect(width(plain) == 300 && width(ends) < 270)
    }
}
