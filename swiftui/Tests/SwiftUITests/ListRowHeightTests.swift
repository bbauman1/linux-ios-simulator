import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

/// Heights measured on iOS 18.0 and 27.2
@MainActor struct ListRowHeightTests {
    private func next(_ row: some View, ios: Int) -> CGFloat {
        let h = phone(Form { row; Text("Next") }, ios: ios)
        h.update()
        return h.element(label: "Next").map { CGFloat($0.frame[1]) } ?? 0
    }
    @Test(arguments: [18, 27]) func longValuesKeepTheMargins(ios: Int) {
        let text = "One two three four five six seven eight nine ten eleven twelve thirteen fourteen"
        let asValue = next(LabeledContent("A") { Text(text).frame(width: 200, alignment: .leading) }, ios: ios)
        let alone = next(Text(text).frame(width: 200, alignment: .leading), ios: ios)
        #expect(abs(asValue - alone) < 0.5)
    }
    @Test func controlsBelowATextReachIntoTheMarginsOnIOS27() {
        func stack(_ control: some View) -> some View { VStack(alignment: .leading, spacing: 0) { Text("Title"); control } }
        // As high as two texts on iOS 27, and as the control itself on iOS 18
        let texts = (next(stack(Text("Two")), ios: 18), next(stack(Text("Two")), ios: 27))
        let toggle = Toggle("Two", isOn: .constant(true)), stepper = Stepper("Two", value: .constant(1))
        #expect(abs(next(stack(toggle), ios: 27) - texts.1) < 0.5 && abs(next(stack(stepper), ios: 27) - texts.1) < 0.5)
        #expect(abs(next(stack(toggle), ios: 18) - texts.0 - (31 - 20 - 1 / 3)) < 0.5)
    }
    @Test(arguments: [18, 27]) func aValueOfSeveralViewsShowsAll(ios: Int) {
        let h = phone(Form { LabeledContent("A") { Text("First"); Text("Second") } }, ios: ios)
        h.update()
        #expect(h.labels.joined(separator: " ").contains("First") && h.labels.joined(separator: " ").contains("Second"))
    }
}
