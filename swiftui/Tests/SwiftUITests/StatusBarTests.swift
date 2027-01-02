import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct StatusBarTests {
    @Test func appsCanHideTheHomeIndicator() {
        let h = phone(Text("a").persistentSystemOverlays(.hidden)), plain = phone(Text("a"))
        _ = (h.render(), plain.render())
        #expect(h.statusBar.hidesHomeIndicator && !plain.statusBar.hidesHomeIndicator)
    }
    @Test func appsHideTheStatusBar() {
        struct Page: View {
            @State private var isHidden = false
            @State private var showsCover = false
            var body: some View {
                VStack { Button("Hide") { isHidden.toggle() }; Button("Cover") { showsCover = true } }
                    .statusBarHidden(isHidden)
                    .fullScreenCover(isPresented: $showsCover) { Button("Close") { showsCover = false } }
            }
        }
        let h = phone(Page())
        #expect(!h.statusBar.isHidden)
        h.element(label: "Hide").map { _ = h.tap($0) }
        h.render()
        #expect(h.statusBar.isHidden)
        // A cover decides for itself.
        h.element(label: "Cover").map { _ = h.tap($0) }
        h.render()
        #expect(h.labels.contains("Close") && !h.statusBar.isHidden)
        h.element(label: "Close").map { _ = h.tap($0) }
        h.render()
        #expect(h.statusBar.isHidden)
    }
    @Test func aSheetLeavesTheStatusBarAlone() {
        let h = phone(Text("Page").sheet(isPresented: .constant(true)) { Text("Sheet").statusBarHidden() })
        #expect(h.labels.contains("Sheet") && !h.statusBar.isHidden)
    }
    @Test func barsHaveALookOfTheirOwn() {
        struct Scheme: View {
            let name: String
            @Environment(\.colorScheme) private var scheme
            var body: some View { Text(verbatim: "\(name) \(scheme == .dark ? "dark" : "light")") }
        }
        func page(_ visibility: Visibility) -> some View {
            NavigationStack {
                Scheme(name: "page").toolbar { Scheme(name: "bar") }.navigationTitle("Title").navigationBarTitleDisplayMode(.inline)
                    .toolbarColorScheme(.dark, for: .navigationBar).toolbarBackground(visibility, for: .navigationBar)
            }
        }
        let h = phone(page(.visible))
        #expect(h.labels.contains("bar dark") && h.labels.contains("page light"))
        #expect(h.statusBar.scheme == .dark)
        // Without a background there is nothing to stand out from.
        let clear = phone(page(.automatic))
        #expect(clear.labels.contains("bar light") && clear.statusBar.scheme == nil)
        // On glass, a bar has no background and follows all the same.
        let glass = phone(page(.automatic), ios: 27)
        #expect(glass.labels.contains("bar dark") && glass.statusBar.scheme == .dark)
    }
    @Test func pagesChangeTheTabBar() {
        func color(_ scheme: ColorScheme?) -> some View {
            TabView {
                Text("One").tabItem { Text("First") }.toolbarBackground(.visible, for: .tabBar).toolbarBackground(Color.red, for: .tabBar).toolbarColorScheme(scheme, for: .tabBar)
                Text("Two").tabItem { Text("Second") }
            }
        }
        func reds(_ h: ViewHost) -> Int {
            func count(_ node: RenderNode) -> Int {
                var own = 0
                if case .shape(_, .color(let color), _) = node.content, color.red > 0.9, color.green < 0.4 { own = 1 }
                return node.children.map(count).reduce(own, +)
            }
            return count(h.render())
        }
        let h = phone(color(.dark))
        #expect(reds(h) == 1)
        // The second page asks for nothing.
        h.element(label: "Second").map { _ = h.tap($0) }
        #expect(reds(h) == 0)
    }
    @Test func onlyTheScreenThatShowsHidesBars() {
        let tabs = phone(TabView {
            Text("One").toolbar(.hidden, for: .tabBar).tabItem { Text("First") }
            Text("Two").tabItem { Text("Second") }
        })
        #expect(!tabs.labels.contains("Second"))
        // What is set on several tabs together counts for each, and other tabs' own settings still don't
        let group = phone(TabView {
            Group {
                Text("One").tabItem { Text("First") }
                Text("Two").tabItem { Text("Second") }
            }.toolbar(.hidden, for: .tabBar)
        })
        #expect(!group.labels.contains("Second"))
        let other = phone(TabView {
            Group {
                Text("One").tabItem { Text("First") }
                Text("Two").toolbar(.hidden, for: .tabBar).tabItem { Text("Second") }
            }
        })
        #expect(other.labels.contains("Second"))
        struct Page: View {
            @State private var tab = 0
            var body: some View {
                TabView(selection: $tab) {
                    Button("Go") { tab = 1 }.toolbar(.hidden, for: .tabBar).statusBarHidden().tabItem { Text("First") }.tag(0)
                    Text("Two").tabItem { Text("Second") }.tag(1)
                }
            }
        }
        let h = phone(Page())
        #expect(!h.labels.contains("Second") && h.statusBar.isHidden)
        h.element(label: "Go").map { _ = h.tap($0) }
        h.render()
        #expect(h.labels.contains("Second") && !h.statusBar.isHidden)

        let stack = phone(NavigationStack { NavigationLink("Next") { Text("Detail") }.statusBarHidden() })
        stack.render()
        #expect(stack.statusBar.isHidden)
        stack.element(label: "Next").map { _ = stack.tap($0) }
        stack.render()
        #expect(stack.labels.contains("Detail") && !stack.statusBar.isHidden)
    }
}
