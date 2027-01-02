@testable @_spi(Host) import SwiftUI
import Testing
import ExampleApps

@MainActor @Suite struct LayoutTests {
    @Test func rootIsCentered() {
        #expect(host(300, 200, Box("a", 100, 50)).frame("a") == [100, 75, 100, 50])
    }
    @Test func stackUsesDefaultSpacingAndCenters() {
        let h = host(300, 200, VStack { Box("a", 100, 20); Box("b", 40, 30) })
        #expect(h.frame("a") == [100, 71, 100, 20])
        #expect(h.frame("b") == [130, 99, 40, 30])
    }
    @Test func flexibleChildrenShareWhatFixedOnesLeave() {
        let h = host(300, 200, HStack(spacing: 10) { Box("a"); Box("b", 80, nil); Box("c") })
        #expect(h.frame("a") == [0, 0, 100, 200])
        #expect(h.frame("b") == [110, 0, 80, 200])
        #expect(h.frame("c") == [200, 0, 100, 200])
    }
    @Test func layoutPriorityGoesFirst() {
        let h = host(100, 20, HStack(spacing: 0) {
            Text("aaaaaaaa").accessibilityIdentifier("low")
            Text("bbbbbbbb").layoutPriority(1).accessibilityIdentifier("high")
        }.lineLimit(1))
        #expect(h.frame("high")?[2] == 80)
        #expect(h.frame("low")?[2] == 20)
    }
    @Test func spacerPushesApart() {
        let h = host(300, 50, HStack { Box("a", 20, 20); Spacer(); Box("b", 20, 20) })
        #expect(h.frame("a")?[0] == 0)
        #expect(h.frame("b")?[0] == 280)
    }
    @Test func longTextGetsSpaceBeforeSpacer() {
        let h = host(200, 50, HStack { Text("aaaaaaaaaaaaaaa").accessibilityIdentifier("t"); Spacer(); Box("b", 20, 20) })
        #expect(h.frame("t")?[2] == 150)
    }
    @Test func textWraps() {
        #expect(host(100, 200, Text("aaaa bbbb cccc").accessibilityIdentifier("t")).frame("t") == [5, 80, 90, 40])
    }
    @Test func baselineAlignment() {
        let h = host(300, 200, HStack(alignment: .firstTextBaseline, spacing: 0) { Text("a").accessibilityIdentifier("t"); Box("b", 10, 40) })
        // The box has no text, so its baseline is its bottom edge.
        #expect(h.frame("t")![1] + 15 == h.frame("b")![1] + 40)
    }
    @Test func customAlignmentGuideCrossesContainers() {
        struct Mark: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { 0 } }
        func gap(_ guide: HorizontalAlignment) -> Double {
            let h = host(300, 200, VStack(alignment: guide, spacing: 0) {
                Box("a", 100, 10)
                HStack(spacing: 0) { Box("b", 50, 10).alignmentGuide(guide) { _ in -20 } }
            })
            return h.frame("b")![0] - h.frame("a")![0]
        }
        #expect(gap(HorizontalAlignment(Mark.self)) == 20)
        // Measured on iOS: the built-in edges and centers stay inside.
        #expect(gap(.leading) == 0)
    }
    @Test func flexibleFrames() {
        let h = host(300, 200, VStack(spacing: 0) {
            Box("fill", 50, 10).frame(maxWidth: .infinity, alignment: .trailing)
            Text("abc").frame(minWidth: 100, alignment: .leading).accessibilityIdentifier("min").background(Box("minBack"))
            Color.red.frame(minWidth: 10, maxWidth: 120, maxHeight: 10).background(Box("max"))
        })
        #expect(h.frame("fill")?[0] == 250)
        #expect(h.frame("minBack")?[2] == 100)
        #expect(h.frame("max")?[2] == 120)
    }
    @Test func paddingAndGroup() {
        let h = host(300, 200, HStack(spacing: 0) { Group { Box("a", 10, 10); Box("b", 10, 10) }.padding(5) })
        #expect(h.frame("b")![0] - h.frame("a")![0] == 20)
    }
    @Test func aspectRatio() {
        let h = host(300, 100, HStack(spacing: 0) {
            Box("fit").aspectRatio(2, contentMode: .fit).frame(width: 100, height: 100)
            Box("fill").aspectRatio(2, contentMode: .fill).frame(width: 100, height: 100)
        })
        #expect(h.frame("fit") == [50, 25, 100, 50])
        #expect(h.frame("fill") == [100, 0, 200, 100])
    }
    @Test func offsetDoesNotAffectLayout() {
        let h = host(100, 100, VStack(spacing: 0) { Box("a", 10, 10).offset(x: 30, y: 5); Box("b", 10, 10) })
        #expect(h.frame("a") == [75, 45, 10, 10])
        #expect(h.frame("b") == [45, 50, 10, 10])
    }
    @Test func rightToLeft() {
        let h = host(300, 50, HStack(spacing: 0) { Box("a", 20, 20); Spacer(); Box("b", 30, 20).padding(.leading, 5) }.environment(\.layoutDirection, .rightToLeft))
        #expect(h.frame("a")?[0] == 280)
        #expect(h.frame("b")?[0] == 0)
    }
    @Test func geometryReader() {
        let h = host(200, 100, VStack(spacing: 0) {
            Box("top", 10, 40)
            GeometryReader { proxy in
                Box("half", proxy.size.width / 2, proxy.frame(in: .global).minY)
            }
        })
        #expect(h.frame("half") == [0, 40, 100, 40])
        h.size = CGSize(width: 100, height: 100)
        #expect(h.frame("half") == [0, 40, 50, 40])
    }
    @Test func lazyGrid() {
        let h = host(210, 100, LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 5) {
            ForEach(0..<3) { Box("\($0)", nil, 20) }
        })
        #expect(h.frame("1")?[0] == 110)
        #expect(h.frame("1")?[2] == 100)
        #expect(h.frame("2")![1] - h.frame("0")![1] == 25)
    }
    @Test func customLayout() {
        struct Diagonal: Layout {
            func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
                let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
                return CGSize(width: sizes.map(\.width).reduce(0, +), height: sizes.map(\.height).reduce(0, +))
            }
            func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
                var point = bounds.origin
                for subview in subviews {
                    subview.place(at: point, proposal: .unspecified)
                    let size = subview.sizeThatFits(.unspecified)
                    point = CGPoint(x: point.x + size.width, y: point.y + size.height)
                }
            }
        }
        let h = host(100, 100, Diagonal { Box("a", 10, 10); Box("b", 20, 20) })
        #expect(h.frame("b")![0] - h.frame("a")![0] == 10)
        #expect(h.frame("b")![1] - h.frame("a")![1] == 10)
    }
    @Test func viewThatFits() {
        let view = ViewThatFits { Box("wide", 200, 10); Box("narrow", 50, 10) }
        #expect(host(300, 50, view).tree(shows: "wide"))
        #expect(host(100, 50, view).tree(shows: "narrow"))
    }
    /// A child larger than the space makes the whole stack larger, and the others fill it. Measured on iOS 27.2, page menu-places of test app 14.
    @Test func whatFillsAZStackIsAsLargeAsItsLargestChild() {
        let h = host(100, 100, ZStack { Box("large", 20, 160); VStack { Box("top", 10, 10); Spacer(); Box("bottom", 10, 10) } })
        #expect(h.frame("bottom")![1] - h.frame("top")![1] == 150)
    }
    @Test func backgroundReachesUnderBars() {
        let h = phone(Text("x").frame(maxWidth: .infinity, maxHeight: .infinity).background(.blue))
        #expect(h.render().leafFrames.contains(CGRect(x: 0, y: 0, width: 402, height: 874)))
        #expect(phone(Color.blue).render().leafFrames.contains(CGRect(x: 0, y: 62, width: 402, height: 778)))
    }
    /// Frames from Apple's iOS 27.2 simulator, in test-apps/01-hello-swiftui/reference.
    @Test func helloMatchesApple() {
        let h = phone(HelloView())
        #expect(h.frame("square") == [141, 200, 120, 120])
        #expect(h.frame("tapButton") == [101, 458, 200, 50])
        // Only the width depends on the font.
        #expect(abs(h.frame("title")![1] - 352.167) < 0.01 && abs(h.frame("title")![3] - 40.667) < 0.01)
        #expect(abs(h.frame("count")![1] - 405.333) < 0.01 && abs(h.frame("count")![3] - 20.333) < 0.01)
        #expect(h.element(identifier: "tapButton")?.role == "button")
        #expect(h.element(identifier: "tapButton")?.label == "Tap me")
    }
}
extension ViewHost {
    func tree(shows id: String) -> Bool { (frame(id)?[0] ?? -1) >= 0 }
}
extension RenderNode {
    var leafFrames: [CGRect] {
        children.isEmpty ? [frame] : children.flatMap(\.leafFrames).map { $0.offsetBy(dx: frame.minX, dy: frame.minY) }
    }
}

/// Distances measured on iOS 18.0 with the page "spacing-inside" of test app 18.
@MainActor @Suite struct UsualDistanceTests {
    private func gap<V: View>(_ content: V) -> Double {
        let h = phone(VStack { Color.red.frame(width: 9, height: 6).accessibilityElement().accessibilityLabel("top"); content; Color.red.frame(width: 9, height: 6).accessibilityElement().accessibilityLabel("bottom") })
        let top = h.element(label: "top")!.frame, bottom = h.element(label: "bottom")!.frame
        return bottom[1] - top[1] - 6
    }
    @Test func stacksKeepWhatIsInside() {
        let text = gap(Text("Ag"))
        #expect(abs(text - 37.33) < 0.5)
        #expect(gap(HStack { Text("Ag"); Spacer() }) == text)
        #expect(gap(ZStack { VStack { Text("Ag") } }) == text)
        // The text counts although it doesn't reach the edge.
        #expect(abs(gap(HStack { Text("Ag"); Color.red.frame(width: 6, height: 40) }) - 57) < 0.5)
        // Padding and a height of its own end that.
        #expect(gap(Text("Ag").frame(height: 40)) == 56)
        #expect(gap(Color.red.frame(height: 20)) == 36)
    }
}
