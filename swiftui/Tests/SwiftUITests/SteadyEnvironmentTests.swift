@_spi(Host) @testable import SwiftUI
import Testing

/// What a view gets from around it stays the same while nothing changes there, however often the views around it run again.
/// Otherwise a page that moves with every frame updates everything in it each time.
@Suite @MainActor struct SteadyEnvironmentTests {
    @MainActor private final class Runs { var all = 0, move: (Double) -> Void = { _ in } }
    private struct Probe: View {
        let runs: Runs
        @Environment(\.self) private var everything
        var body: some View {
            let _ = runs.all += 1
            Text("leaf")
        }
    }
    private struct Moving<Content: View>: View {
        let runs: Runs, content: () -> Content
        @State private var x = 0.0
        var body: some View {
            let _ = runs.move = { x = $0 }
            content().offset(x: x)
        }
    }
    private func check(_ name: String, ios: Int = 18, _ make: @escaping (AnyView) -> some View) {
        let runs = Runs()
        let h = phone(Moving(runs: runs) { make(AnyView(Probe(runs: runs))) }, ios: ios)
        for step in 0..<3 { runs.move(Double(step) / 4); h.render(at: Double(step)) }
        #expect(runs.all > 0, "\(name) doesn't show")
        runs.all = 0
        for step in 1...3 { runs.move(Double(step)); h.render(at: Double(step + 3)) }
        #expect(runs.all == 0, "\(name) runs its content again")
    }
    private struct Dashed: ButtonStyle { let width: Int; func makeBody(configuration: Configuration) -> some View { configuration.label } }

    @Test(arguments: [18, 27]) func containersKeepIt(ios: Int) {
        check("list", ios: ios) { leaf in List { leaf } }
        check("form", ios: ios) { leaf in Form { Section("x") { leaf; Toggle("a", isOn: .constant(true)) } } }
        check("stack", ios: ios) { leaf in NavigationStack { leaf.navigationTitle("x").toolbar { Button("Add") {} } } }
        check("pushed", ios: ios) { leaf in NavigationStack(path: .constant([1])) { Text("root").navigationDestination(for: Int.self) { _ in leaf } } }
        check("tabs", ios: ios) { leaf in TabView { leaf.tabItem { Text("a") }; Text("b").tabItem { Text("b") } } }
        check("search", ios: ios) { leaf in NavigationStack { List { leaf }.searchable(text: .constant("")) } }
        check("sheet", ios: ios) { leaf in Text("x").sheet(isPresented: .constant(true)) { leaf } }
        check("cover", ios: ios) { leaf in Text("x").fullScreenCover(isPresented: .constant(true)) { NavigationStack { leaf } } }
        check("scroll", ios: ios) { leaf in ScrollView { LazyVStack { leaf } }.scrollIndicators(.hidden).scrollDisabled(false) }
    }
    @Test func modifiersKeepIt() {
        check("styles") { $0.buttonStyle(Dashed(width: 1)).toggleStyle(.switch).labelStyle(.iconOnly).textFieldStyle(.roundedBorder).listStyle(.plain).pickerStyle(.menu) }
        check("more styles") { $0.progressViewStyle(.linear).groupBoxStyle(.automatic).gaugeStyle(.accessoryLinear).menuStyle(.button).formStyle(.columns).labeledContentStyle(.automatic) }
        check("texts") { $0.font(.title).bold().underline().textCase(.uppercase).lineLimit(2).foregroundStyle(.red, .blue).tint(.green) }
        check("flags") { $0.disabled(false).redacted(reason: []).controlSize(.large).labelsHidden().dynamicTypeSize(...DynamicTypeSize.large) }
        var sum = 0
        check("actions") { [start = sum] in $0.onSubmit { sum = start + 1 }.refreshable { print(start) } }
    }
    @Test func changesStillArrive() {
        struct Page: View {
            let show: (@escaping (Int) -> Void) -> Void, submitted: (Int) -> Void
            @State private var number = 1
            @State private var text = ""
            var body: some View {
                let _ = show { number = $0 }
                VStack {
                    TextField("name", text: $text).accessibilityIdentifier("name")
                    Button("press") { submitted(10 + number) }.disabled(number == 2)
                }
                .onSubmit { submitted(number) }
            }
        }
        var set: ((Int) -> Void)!, submitted: [Int] = []
        let h = phone(Page(show: { set = $0 }, submitted: { submitted.append($0) }))
        h.render(at: 0)
        h.tap(h.control(label: "press"))
        #expect(submitted == [11])
        set(2)
        h.render(at: 1)
        h.tap(h.control(label: "press"))
        #expect(submitted == [11])
        h.tap(h.element(identifier: "name"))
        h.pressKey("return")
        #expect(submitted == [11, 2])
    }
}
