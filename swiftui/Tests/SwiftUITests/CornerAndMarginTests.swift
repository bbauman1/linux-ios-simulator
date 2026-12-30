import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

@MainActor struct CornerAndMarginTests {
    /// Corners have the same center as the container's: 30 round, 10 away, is 20.
    @Test func concentricCornersFollowTheContainer() {
        let area = ContainerArea(shape: RoundedRectangle(cornerRadius: 30), frame: CGRect(x: 0, y: 0, width: 200, height: 100), origin: .zero)
        #expect(area.radius(.topLeading, for: CGRect(x: 10, y: 10, width: 180, height: 80)) == 20)
        #expect(area.radius(.bottomTrailing, for: CGRect(x: 10, y: 10, width: 50, height: 20)) == 0)
        #expect(area.radius(.topLeading, for: CGRect(x: 10, y: 10, width: 50, height: 20)) == 20)
        // Without a container only the least radius counts.
        let rect = CGRect(x: 0, y: 0, width: 100, height: 100)
        #expect(ConcentricRectangle().path(in: rect).contains(CGPoint(x: 1, y: 1)))
        #expect(!ConcentricRectangle(corners: .concentric(minimum: 20)).path(in: rect).contains(CGPoint(x: 1, y: 1)))
        let top = ConcentricRectangle(uniformTopCorners: 20, uniformBottomCorners: .fixed(0)).path(in: rect)
        #expect(!top.contains(CGPoint(x: 99, y: 1)) && top.contains(CGPoint(x: 99, y: 99)))
        #expect(Capsule().corners(in: CGSize(width: 100, height: 40))?.topLeading == .fixed(20))
    }
    @Test func sectionMarginsMoveRows() throws {
        func frame(_ margin: CGFloat?, _ edges: Edge.Set) throws -> [Double] {
            let h = phone(List { Section { Button("Row") {} }.listSectionMargins(edges, margin) }, ios: 18)
            return try #require(h.element(label: "Row")).frame
        }
        let usual = try frame(nil, .all), wide = try frame(0, .horizontal), low = try frame(100, .top)
        #expect(wide[0] < usual[0] && wide[1] == usual[1])
        #expect(low[1] > usual[1] && low[0] == usual[0])
    }
    @Test func activationPointsMoveTheTap() throws {
        let h = phone(Text("Here").frame(width: 100, height: 40).accessibilityActivationPoint(UnitPoint(x: 0.25, y: 0.5)), ios: 18)
        let e = try #require(h.element(label: "Here"))
        let point = try #require(e.activationPoint)
        // A quarter of the 100 points around the text, whose own middle is in the middle of them.
        #expect(abs(point.x - (e.frame[0] + e.frame[2] / 2 - 25)) < 0.5)
    }
    @Test func namesForAssistiveAppsCompile() {
        struct Item: Identifiable { let id: Int, name: String }
        let items = [Item(id: 1, name: "One")]
        let h = phone(VStack {
            Text("Title").accessibilityHeading(.h1)
            Slider(value: .constant(0.5)).sliderThumbVisibility(.hidden)
            Text("Styled").foregroundStyle(.placeholder)
        }
        .accessibilityRotor("Items") { ForEach(items) { AccessibilityRotorEntry($0.name, id: $0.id) } }
        .accessibilityRotor(.headings, entries: items, entryLabel: \.name), ios: 18)
        #expect(h.labels.contains("Title") && h.labels.contains("Styled"))
        var set: AccessibilityTechnologies = [.voiceOver]
        #expect(set.contains(.voiceOver) && !set.contains(.switchControl))
        set.insert(.switchControl); #expect(set == [.voiceOver, .switchControl])
    }
}
