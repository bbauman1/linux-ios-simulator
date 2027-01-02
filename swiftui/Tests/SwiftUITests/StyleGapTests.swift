import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct StyleGapTests {
    struct Boxed: LabeledContentStyle {
        @Environment(\.isEnabled) private var isEnabled
        func makeBody(configuration: Configuration) -> some View {
            VStack { configuration.label; Text(isEnabled ? "on" : "off"); LabeledContent(configuration) }
        }
    }
    @Test func labeledContentCanHaveAStyle() {
        let h = phone(LabeledContent("Size", value: "Large").labeledContentStyle(Boxed()))
        #expect(h.labels.contains("on") && h.labels.contains("Size"))
        #expect(phone(LabeledContent("Size", value: "Large").labeledContentStyle(.automatic)).labels == phone(LabeledContent("Size", value: "Large")).labels)
    }
    struct Titled: FormStyle {
        func makeBody(configuration: Configuration) -> some View { VStack { Text("Header"); Form(configuration) } }
    }
    @Test func formsCanHaveAStyle() {
        let h = phone(Form { Text("One") }.formStyle(Titled()))
        #expect(h.labels == ["Header", "One"])
        #expect(phone(Form { Text("One") }.formStyle(.grouped)).labels == ["One"])
        #expect(phone(Form { Text("One") }.formStyle(.columns)).labels == ["One"])
    }
    struct SearchScreen: View {
        @State var text = ""
        struct Results: View {
            @Environment(\.isSearching) private var isSearching
            @Environment(\.dismissSearch) private var dismissSearch
            var body: some View { Text(isSearching ? "searching" : "resting"); Button("Stop") { dismissSearch() } }
        }
        var body: some View { NavigationStack { List { Results(); Text("query \(text)") }.searchable(text: $text).toolbarTitleDisplayMode(.inline).navigationTitle("Fruit") } }
    }
    struct EmptySearch: View {
        @State var text = ""
        var body: some View { NavigationStack { VStack { ContentUnavailableView.search; Button("Go") { text = "zebra" } }.searchable(text: $text) } }
    }
    @Test func noResultsNamesWhatWasSearchedFor() {
        #expect(phone(ContentUnavailableView.search(text: "zebra")).labels.contains("No Results for “zebra”"))
        #expect(phone(ContentUnavailableView.search).labels.contains("No Results"))
        let h = phone(EmptySearch())
        #expect(h.labels.contains("No Results"))
        h.tap(h.element(label: "Go"))
        #expect(h.labels.contains("No Results for “zebra”"))
    }
    /// On iOS 18.0 two sections with spacings of their own share them, and one next to a section without any has all of it.
    @Test func aSectionHasItsOwnSpacing() {
        let h = phone(List {
            Section { Text("a") }
            Section { Text("b") }.listSectionSpacing(6)
            Section { Text("c") }.listSectionSpacing(20)
            Section { Text("d") }
            Section { Text("e") }.listSectionSpacing(80)
        })
        let tops = ["a", "b", "c", "d", "e"].map { h.element(label: $0)!.frame[1] }
        let gaps = zip(tops, tops.dropFirst()).map { $1 - $0 }
        #expect(zip(gaps, [0.0, 7, 14, 74]).allSatisfy { abs($0 - gaps[0] - $1) < 0.01 })
    }
    @Test func aViewKnowsAboutTheSearchAndEndsIt() throws {
        let h = phone(SearchScreen())
        #expect(h.labels.contains("resting"))
        let field = try #require(h.element(label: "Search"))
        h.tap(field)
        #expect(h.labels.contains("searching"))
        let stop = try #require(h.element(label: "Stop"))
        h.tap(stop)
        #expect(h.labels.contains("resting"))
    }
    @Test func theTitleCanStayDuringASearch() throws {
        func searching(_ behavior: SearchPresentationToolbarBehavior) throws -> [String] {
            let h = phone(SearchScreen().searchPresentationToolbarBehavior(behavior))
            h.tap(try #require(h.element(label: "Search")))
            return h.labels
        }
        let kept = try searching(.avoidHidingContent), usual = try searching(.automatic)
        #expect(kept.contains("searching") && kept.contains("Fruit") && kept.contains("Cancel"))
        #expect(usual.contains("searching") && !usual.contains("Fruit"))
    }
    @Test func rowsCanBeCards() throws {
        func gap(_ spacing: CGFloat?) throws -> Double {
            let h = phone(List { Text("One"); Text("Two") }.listRowSpacing(spacing))
            return try #require(h.element(label: "Two")).frame[1] - #require(h.element(label: "One")).frame[1]
        }
        #expect(try abs(gap(12) - gap(nil) - 12) < 0.01)
    }
    struct PickScreen: View {
        @State var fruit = "Apple"
        var body: some View {
            NavigationStack { Form {
                Picker("Fruit", selection: $fruit) { Text("Apple").tag("Apple"); Text("Pear").tag("Pear") }.pickerStyle(.navigationLink)
                Text("chose \(fruit)")
            } }
        }
    }
    @Test func aPickerCanOpenAScreen() throws {
        let h = phone(PickScreen())
        func press(_ label: String) throws { let e = try #require(h.element(label: label)); h.tap(e) }
        try press(#require(h.labels.first { $0.contains("Fruit") }))
        try press("Pear")
        #expect(h.labels.contains("chose Pear"))
    }
    struct Halves: ScrollTargetBehavior {
        func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
            #expect(context.axes == .vertical && context.containerSize.height == 400)
            target.rect.origin.y = (target.rect.minY / 200).rounded() * 200
        }
    }
    @Test func anAppCanChooseWhereAFlickEnds() throws {
        let h = host(300, 400, ScrollView { ForEach(0..<40) { Text("Row \($0)").frame(height: 50) } }.scrollTargetBehavior(Halves()))
        let before = try #require(h.element(label: "Row 6")).frame[1]
        h.scroll(at: CGPoint(x: 150, y: 300), by: CGSize(width: 0, height: -110), isFlick: true)
        #expect(try abs(before - #require(h.element(label: "Row 6")).frame[1] - 200) < 0.5)
    }
    @Test func anEllipticalGradientFillsItsBox() {
        let paint = EllipticalGradient(colors: [.red, .blue]).paint(in: EnvironmentValues())
        guard case .elliptical(let stops, let center, let start, let end) = paint else { Issue.record("not elliptical"); return }
        #expect(stops.count == 2 && center == .center && start == .zero && end == CGSize(width: 0.5, height: 0.5))
        let moved = paint.moved(from: CGRect(x: 0, y: 0, width: 100, height: 50), to: CGRect(x: 0, y: 0, width: 200, height: 200))
        guard case .elliptical(_, let there, _, let size) = moved else { return }
        #expect(there == UnitPoint(x: 0.25, y: 0.125) && size == CGSize(width: 0.25, height: 0.125))
    }
    @Test func aTransactionTellsWhenItIsOver() async throws {
        var isDone = false, transaction = Transaction(animation: .linear(duration: 0.05))
        transaction.addAnimationCompletion { isDone = true }
        withTransaction(transaction) {}
        #expect(!isDone)
        try await Task.sleep(for: .milliseconds(300))
        #expect(isDone)
    }
    @Test func labelsAndButtonsTakeTheirSizes() throws {
        func gap(_ spacing: CGFloat) throws -> Double { try #require(phone(Label("Title", systemImage: "star").labelIconToTitleSpacing(spacing)).element(label: "Title")).frame[0] }
        #expect(try abs(gap(30) - gap(10) - 10) < 0.01)
        let h = phone(Button("Go") {}.buttonStyle(.bordered).buttonSizing(.flexible))
        #expect(try #require(h.element(label: "Go")).frame[2] > 390)
    }
    /// Measured on iOS 27.2: x, width and height of the icon. The titles start at 76 whatever the icon's size.
    @Test func iconsInListsGetAColumnOfTheirOwn() throws {
        final class Seen { var frames: [String: CGRect] = [:] }
        let seen = Seen()
        func row<I: View>(_ name: String, _ icon: I) -> some View {
            Label { Text(name).onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { seen.frames[name + " title"] = $0 } } icon: { icon.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { seen.frames[name] = $0 } }
        }
        func picture(_ ratio: CGFloat, _ mode: ContentMode) -> some View { Color.red.aspectRatio(ratio, contentMode: mode) }
        let h = phone(List {
            row("wide", picture(1.5, .fit)); row("tall", picture(2.0 / 3, .fit)); row("square", picture(1, .fit))
            row("wide circle", picture(1.5, .fill).clipShape(Circle())); row("tall circle", picture(2.0 / 3, .fill).clipShape(Circle())); row("square circle", picture(1, .fill).clipShape(Circle()))
            row("shape", Circle())
        }, ios: 27)
        _ = h.element(label: "wide")
        let measured: [(String, Double, Double, Double)] = [("wide", 36, 24, 16), ("tall", 40.67, 14.67, 22), ("square", 37, 22, 22), ("wide circle", 31.5, 33, 22),
                                                            ("tall circle", 36, 24, 36), ("square circle", 36, 24, 24), ("shape", 37, 22, 22)]
        for (name, x, width, height) in measured {
            let icon = try #require(seen.frames[name]), title = try #require(seen.frames[name + " title"])
            #expect(abs(icon.minX - x) < 0.5 && abs(icon.width - width) < 0.5 && abs(icon.height - height) < 0.5, "\(name): \(icon)")
            #expect(abs(title.minX - 76) < 0.5, "\(name): \(title)")
        }
    }
    /// Measured on iOS 27.2: no red at all behind a stack or tabs, and a red screen behind pages that are swiped.
    @Test func stacksAndTabsCoverWhatIsBehindThem() {
        func covers<V: View>(_ view: V) -> Int {
            func count(_ node: RenderNode) -> Int {
                var fills = false
                if case .shape = node.content { fills = node.frame.size == CGSize(width: 402, height: 874) }
                return (fills && node.opacity > 0 ? 1 : 0) + node.children.reduce(0) { $0 + count($1) }
            }
            return count(phone(view, ios: 27).render())
        }
        let text = Text("One"), bare = covers(text.frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.red))
        #expect(covers(NavigationStack { text }.background(Color.red)) == bare + 1)
        #expect(covers(TabView { Tab { text } }.background(Color.red)) == bare + 1)
        #expect(covers(TabView { Tab { text } }.tabViewStyle(.page).background(Color.red)) == bare)
    }
    @Test func linearColorsGoBothWays() {
        var color = Color.Resolved(red: 0.5, green: 0, blue: 1)
        #expect(abs(color.linearRed - 0.2140) < 0.001 && color.linearBlue == 1)
        color.linearRed = 1
        #expect(abs(color.red - 1) < 0.0001)
    }
    /// A gradient is a view and a style, and both have `opacity`. The place decides which one is meant, also when the number has to be calculated.
    @Test func gradientsWithACalculatedOpacityFitEverywhere() {
        struct Page: View {
            let fade: CGFloat, gradient = LinearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .bottom)
            var body: some View {
                gradient.opacity(Double(fade)).frame(height: 10)
                Text("One").background(gradient.opacity(1 - fade)).overlay(gradient.opacity(1 - fade / 2)).foregroundStyle(gradient.opacity(fade))
                Rectangle().fill(gradient.opacity(1 - fade)).overlay { gradient.opacity(fade) }
            }
        }
        #expect(phone(VStack { Page(fade: 0.5) }).element(label: "One") != nil)
    }
}

@MainActor @Suite struct VariableSymbolTests {
    @Test func symbolsKeepTheirValue() {
        let h = phone(HStack { Image(systemName: "wifi", variableValue: 0.4); Image(systemName: "wifi") })
        var values: [Double?] = []
        func look(_ n: RenderNode) {
            if case .image(let source, _) = n.content, case .system(let request) = source { values.append(request.value) }
            n.children.forEach(look)
        }
        look(h.render())
        #expect(values == [0.4, nil])
    }
}

// Apple's protocols that build on another one are for the main actor themselves, so what extends them may build content.
extension CustomizableToolbarContent {
    @ToolbarContentBuilder func shownAsIs(_ flag: Bool) -> some CustomizableToolbarContent { if flag { self } else { self } }
}
private struct Faded: AnimatableModifier {
    var animatableData = 0.5
    func body(content: Content) -> some View { content.opacity(animatableData) }
}
extension AnimatableModifier { @ViewBuilder fileprivate func both() -> some View { Text("A").modifier(self); Text("B") } }
@Test @MainActor func customizableToolbarContentIsForTheMainActor() {
    _ = ToolbarItem(id: "a") { Text("A") }.shownAsIs(true)
    _ = Faded().both()
}
@Test @MainActor func linesMoveApartByAMultiple() throws {
    func height(_ multiple: CGFloat) throws -> Double {
        try #require(phone(Text("one\ntwo\nthree").accessibilityIdentifier("a").environment(\._lineHeightMultiple, multiple)).element(label: "one\ntwo\nthree")).frame[3]
    }
    let usual = try height(0)
    #expect(try height(1) == usual && height(0.8) == usual && height(2) > usual * 1.5)
}
private struct Dynamic: Hashable, ShapeStyle {
    let light: Color, dark: Color
    func resolve(in environment: EnvironmentValues) -> Color.Resolved { (environment.colorScheme == .dark ? dark : light).resolve(in: environment) }
}
@Test func aColorFromAStyleOfTheAppsOwn() {
    let color = Color(Dynamic(light: .black, dark: .white))
    var dark = EnvironmentValues(); dark.colorScheme = .dark
    #expect(color.resolve(in: EnvironmentValues()).red == 0 && color.resolve(in: dark).red == 1)
    #expect(color == Color(Dynamic(light: .black, dark: .white)) && color != Color(Dynamic(light: .white, dark: .black)))
    #expect(abs(color.opacity(0.5).resolve(in: dark).opacity - 0.5) < 0.001)
    #expect(Color(.white) == Color.white)  // a color is such a style too
}
