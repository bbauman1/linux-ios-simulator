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
    @Test func contentMarginsMoveTheRowsOfAList() throws {
        func top(_ margin: CGFloat, _ style: some ListStyle) throws -> Double {
            try #require(phone(List { Button("Row") {} }.listStyle(style).contentMargins(.top, margin, for: .scrollContent), ios: 18).element(label: "Row")).frame[1]
        }
        #expect(try top(44, .plain) == top(0, .plain) + 44)
    }
    /// The first layout can come before the page has its bars.
    @Test func aGeometryReaderTellsWhenTheSafeAreaChanges() throws {
        struct Page: View {
            @State private var top: CGFloat = -1
            var body: some View {
                GeometryReader { proxy in
                    ZStack(alignment: .top) { Text("top \(Int(top))") }.ignoresSafeArea(.container, edges: .top)
                        .onAppear { top = proxy.safeAreaInsets.top }
                        .onChange(of: proxy.safeAreaInsets.top) { _, new in top = new }
                }.ignoresSafeArea(.keyboard)
            }
        }
        let h = ViewHost(size: CGSize(width: 402, height: 874), rootView: Page())
        _ = h.render()
        #expect(h.labels.contains("top 0"))
        h.safeAreaInsets = EdgeInsets(top: 100, leading: 0, bottom: 34, trailing: 0)
        _ = h.render()
        #expect(h.labels.contains("top 100"))
        // Heights in thirds of a point don't add up exactly.
        let context = RenderContext(host: h, container: CGRect(x: 0, y: 0, width: 402, height: 874), safeArea: CGRect(x: 0, y: 100.66666666666666, width: 402, height: 739.3333333333334))
        #expect(context.proxy(for: CGRect(x: 0, y: 100.66666666666669, width: 402, height: 739.3333333333333)).safeAreaInsets.top > 100)
        // Made for its size before it is in a window, as a page of UIKit's that has constraints
        let early = ViewHost(size: .zero, rootView: Page())
        early.isInWindow = false
        _ = early.accessibilityElements()
        early.isInWindow = true
        early.size = CGSize(width: 402, height: 874); early.safeAreaInsets = h.safeAreaInsets
        _ = early.render()
        #expect(early.labels.contains("top 100"))
        early.safeAreaInsets = EdgeInsets(); early.size.height = 100_000
        _ = early.accessibilityElements()
        early.size.height = 874; early.safeAreaInsets = h.safeAreaInsets
        _ = early.accessibilityElements(); _ = early.render()
        #expect(early.labels.contains("top 100"))
    }
    @Test func aHeaderBelowTheSafeAreaFindsItsPlace() throws {
        struct BottomKey: PreferenceKey { static let defaultValue: CGFloat = 0; static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() } }
        struct Page: View {
            @State private var top: CGFloat = 0
            @State private var bottom: CGFloat = 0
            private var header: some View {
                HStack { Text("Header"); Spacer() }.padding(.top, top).background(Color.white)
                    .background { GeometryReader { proxy in Color.clear.preference(key: BottomKey.self, value: proxy.frame(in: .global).maxY) } }
            }
            private var main: some View {
                ZStack(alignment: .top) {
                    VStack(spacing: 0) { Color.clear.frame(height: max(bottom - top, 0)); Text("Feed") }.frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.gray)
                    header
                }
                .ignoresSafeArea(.container, edges: .top)
                .onPreferenceChange(BottomKey.self) { bottom = $0 }
            }
            var body: some View {
                GeometryReader { proxy in
                    main.onAppear { top = proxy.safeAreaInsets.top }.onChange(of: proxy.safeAreaInsets.top) { _, new in top = new }
                }
                .animation(.easeInOut(duration: 0.2), value: false).ignoresSafeArea(.keyboard).task {}
            }
        }
        // Such heights don't add up exactly.
        let h = ViewHost(size: CGSize(width: 402, height: 874), safeAreaInsets: EdgeInsets(top: 100.66666666666666, leading: 0, bottom: 34, trailing: 0), rootView: Page())
        for i in 1...3 { h.advance(to: Double(i)); _ = h.render() }
        #expect(try #require(h.element(label: "Header")).frame[1] >= h.safeAreaInsets.top)
    }
    @Test func segmentsOfAPickerAreEquallyWide() throws {
        let h = phone(Picker("Feed", selection: .constant(0)) { Text("Community").tag(0); Text("You").tag(1) }.pickerStyle(.segmented).fixedSize(), ios: 18)
        let long = try #require(h.element(label: "Community")).frame, short = try #require(h.element(label: "You")).frame
        #expect(abs(long[2] - short[2]) < 0.01 && long[2] > 80 && long[2] < 110)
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
