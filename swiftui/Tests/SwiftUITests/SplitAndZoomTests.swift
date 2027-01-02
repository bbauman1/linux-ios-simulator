import Foundation
@testable @_spi(Host) import SwiftUI
import Testing

@MainActor @Suite struct SplitAndZoomTests {
    private struct Split: View {
        @State var folder: String?
        @State var note: Int?
        var body: some View {
            NavigationSplitView {
                List(["Work", "Home"], id: \.self, selection: $folder) { NavigationLink($0, value: $0) }.navigationTitle("Folders")
            } content: {
                List(selection: $note) { ForEach(1..<4) { Text("\(folder ?? "none") \($0)").tag($0) } }.navigationTitle("Notes")
            } detail: {
                NavigationStack { Text("Note \(note ?? 0)").navigationTitle("Detail") }
            }
        }
    }
    @Test func columnsOpenOnTopOfEachOther() {
        let host = phone(Split())
        #expect(host.labels.contains("Folders") && !host.labels.contains("Notes"))
        host.tap(host.control(label: "Home"))
        #expect(host.labels.contains("Notes") && host.labels.contains("Home 2"))
        host.tap(host.element(label: "Home 2"))
        #expect(host.labels.contains("Note 2"))
        #expect(host.labels.filter { $0 == "Detail" }.count == 1)
        host.tap(host.control(label: "Notes"))
        #expect(host.labels.contains("Home 2") && !host.labels.contains("Note 2"))
        // Going back has cleared the selection, so the same row opens again.
        host.tap(host.element(label: "Home 2"))
        #expect(host.labels.contains("Note 2"))
    }
    private struct Marked: View {
        let name: String
        @Environment(\.isOnChosenRow) var isChosen
        var body: some View { Text(isChosen ? "\(name) chosen" : name) }
    }
    private struct Mail: View {
        @State var folder: String? = "Work"
        var body: some View {
            NavigationSplitView {
                List(selection: $folder) { Section("Mail") { ForEach(["Work", "Home"], id: \.self) { Marked(name: $0) } } }.navigationTitle("Folders")
            } detail: { Button("Go home") { folder = "Home" } }
        }
    }
    /// Also when only the list around the rows changes, and not their data.
    @Test func theChosenRowOfASidebarKnowsIt() {
        let host = host(1210, 834, Mail().environment(\.horizontalSizeClass, .regular).environment(\.verticalSizeClass, .regular))
        #expect(host.labels.contains("Work chosen") && host.labels.contains("Home"))
        host.tap(host.control(label: "Go home"))
        #expect(host.labels.contains("Work") && host.labels.contains("Home chosen"))
        host.tap(host.control(label: "Hide Sidebar"))
        host.tap(host.control(label: "Show Sidebar"))
        #expect(host.labels.contains("Work") && host.labels.contains("Home chosen"))
    }
    private struct Counted: View {
        @State var folder: String? = "Work"
        var body: some View {
            NavigationSplitView {
                List(selection: $folder) { Text("Work").badge(3).tag("Work"); Text("Home").badge(4).tag("Home") }
            } detail: { Text("Detail") }
        }
    }
    /// On iOS 27 the chosen row has the tint, and its count is white like its name.
    @Test func theCountOfTheChosenRowIsWhite() {
        var wide = EnvironmentValues()
        (wide.systemVersion, wide.isWideWindow, wide.horizontalSizeClass) = (27, true, .regular)
        let h = ViewHost(size: CGSize(width: 1210, height: 834), safeAreaInsets: EdgeInsets(top: 24, leading: 0, bottom: 20, trailing: 0), environment: wide, rootView: Counted())
        func isWhite(_ count: String, _ node: RenderNode) -> Bool {
            if case .text(let text) = node.content, text.string == count, case .color(let color)? = text.runs.first?.paint { return color.red == 1 && color.green == 1 && color.opacity == 1 }
            return node.children.contains { isWhite(count, $0) }
        }
        #expect(isWhite("3", h.render()) && !isWhite("4", h.render()))
    }
    private struct Links: View {
        @State var folder: String? = "Work"
        var body: some View {
            List(selection: $folder) {
                NavigationLink(value: "Work") { Marked(name: "Work") }
                NavigationLink(value: "Home") { Marked(name: "Home") }
            }.environment(\.columnKind, .sidebar).environment(\.pickInList) { folder = $0.base as? String; return true }
        }
    }
    /// Links written one by one have no tag. The list knows them by their values.
    @Test func linksInASidebarAreItsRows() throws {
        func boxes(_ node: RenderNode) -> [Bool] { [node.accessibility?.container].compactMap { $0?.type == "cell" ? $0?.selected : nil } + node.children.flatMap(boxes) }
        let host = phone(Links())
        #expect(host.labels.contains("Work chosen") && boxes(host.render()) == [true, false])
        host.tap(host.control(label: "Home"))
        #expect(host.labels.contains("Home chosen") && boxes(host.render()) == [false, true])
    }
    /// The older form has columns too where the window is wide, unless the app asks for a stack.
    @Test func olderNavigationHasColumnsInAWideWindow() {
        func pad(_ view: some View) -> ViewHost { host(834, 1210, view.environment(\.horizontalSizeClass, .regular).environment(\.verticalSizeClass, .regular)) }
        let list = List(1..<3) { i in NavigationLink("Folder \(i)") { Text("Inside \(i)") } }.navigationTitle("Folders")
        let two = pad(NavigationView { list; Text("Choose") })
        #expect(two.labels.contains("Choose") && !two.labels.contains("Folder 1"))
        two.tap(two.control(label: "Show Sidebar"))
        two.tap(two.control(label: "Folder 2"))
        #expect(two.labels.contains("Inside 2") && !two.labels.contains("Choose"))
        // One view leaves the last column empty, with the button at the top.
        let one = pad(NavigationView { list })
        #expect(!one.labels.contains("Folder 1") && (one.control(label: "Show Sidebar")?.frame[1] ?? 999) < 100)
        #expect(pad(NavigationView { list; Text("Choose") }.navigationViewStyle(.stack)).labels.contains("Folder 1"))
        #expect(phone(NavigationView { list; Text("Choose") }).labels.contains("Folder 1"))
    }
    private struct SidebarTabs: View {
        @State var tab = 1
        var body: some View {
            TabView(selection: $tab) {
                Tab("Pinned", systemImage: "pin", value: 0) { Text("page 0") }.tabPlacement(.pinned)
                Tab("One", systemImage: "circle", value: 1) { Text("page 1") }
                Tab("Aside", systemImage: "circle", value: 2) { Text("page 2") }.tabPlacement(.sidebarOnly)
                Tab("Top", systemImage: "circle", value: 3) { Text("page 3") }.defaultVisibility(.hidden, for: .sidebar)
                TabSection("") { Tab("Loose", systemImage: "circle", value: 4) { Text("page 4") } }
                TabSection("Group") { Tab("Inner", systemImage: "circle", value: 5) { Text("page 5") } }.sectionActions { Button("New") {} }
                TabSection("Shut") { Tab("Within", systemImage: "circle", value: 6) { Text("page 6") } }.defaultSectionExpansion(.collapsed)
            }
            .tabViewStyle(.sidebarAdaptable)
            .tabViewSidebarHeader { Text("Header") }.tabViewSidebarFooter { Text("Footer") }.tabViewSidebarBottomBar { Text("Low") }
        }
    }
    @Test func tabsStandWhereTheAppWantsThemInAWideWindow() {
        let view = SidebarTabs().environment(\.horizontalSizeClass, .regular).environment(\.verticalSizeClass, .regular), pad = host(834, 1210, view)
        func x(_ label: String) -> Double? { pad.control(label: label)?.frame[0] }
        // "Top" isn't in the sidebar, and neither in the bar, as on Apple's.
        #expect(x("Aside") == nil && x("Inner") == nil && x("Within") == nil && x("Group") != nil && x("Shut") != nil)
        #expect(x("Top") == nil && x("Loose") == nil && (x("One") ?? 999) < (x("Shut") ?? 0) && (x("Shut") ?? 999) < (x("Pinned") ?? 0))
        pad.tap(pad.element(identifier: "ToggleSidebar")); pad.advance(to: 1)
        for label in ["Pinned", "One", "Aside", "Loose", "Inner", "New"] { #expect(x(label) != nil, "\(label)") }
        #expect(x("Top") == nil && x("Within") == nil)
        #expect(["Header", "Footer", "Low"].allSatisfy(pad.labels.contains))
        pad.tap(pad.control(label: "Shut")); pad.advance(to: 2)
        #expect(x("Within") != nil)
        // A page that has no place in the bar shows there while it is open.
        pad.tap(pad.control(label: "Aside")); pad.advance(to: 3)
        #expect(pad.labels.contains("page 2") && x("Aside") != nil && x("Within") == nil)
    }
    @Test func moreThanFiveTabsAreInAList() {
        // The pinned tab keeps its place, and the last one opens the list.
        let few = phone(SidebarTabs())
        #expect(["One", "Aside", "Pinned", "More"].allSatisfy { few.control(label: $0) != nil } && few.control(label: "Within") == nil)
        few.tap(few.control(label: "More")); few.advance(to: 1)
        #expect(!few.labels.contains("page 1") && few.control(label: "Within") != nil)
        few.tap(few.control(label: "Within")); few.advance(to: 2)
        #expect(few.labels.contains("page 6") && few.control(label: "Inner") == nil)
        few.tap(few.control(label: "One")); few.advance(to: 3)
        #expect(few.labels.contains("page 1"))
        // The tab returns to the page that was open, and a second tap leads to the list.
        few.tap(few.control(label: "More")); few.advance(to: 4)
        #expect(few.labels.contains("page 6") && few.control(label: "Inner") == nil)
        few.tap(few.control(label: "More")); few.advance(to: 5)
        #expect(!few.labels.contains("page 6") && few.control(label: "Inner") != nil)
        // The way back is in a bar above the page's own.
        let stacks = phone(TabView { ForEach(1..<8) { n in NavigationStack { Text("page \(n)").navigationTitle("Title \(n)") }.tabItem { Label("Tab \(n)", systemImage: "circle") } } })
        #expect(stacks.control(label: "Tab 4") != nil && stacks.control(label: "Tab 5") == nil)
        stacks.tap(stacks.element(label: "More")); stacks.advance(to: 1)
        stacks.tap(stacks.control(label: "Tab 6")); stacks.advance(to: 2)
        #expect(stacks.labels.contains("page 6"))
        // Its button is above the bar's.
        stacks.tap(at: CGPoint(x: 30, y: 80)); stacks.advance(to: 3)
        #expect(!stacks.labels.contains("page 6") && stacks.control(label: "Tab 7") != nil)
    }
    @Test func pushedPagesHaveTheTitleOfThePageBefore() {
        func height(_ mode: NavigationBarItem.TitleDisplayMode, _ second: NavigationBarItem.TitleDisplayMode = .automatic) -> CGFloat {
            let host = phone(NavigationStack { NavigationLink("Go") { Text("There").navigationTitle("Second").navigationBarTitleDisplayMode(second) }.navigationTitle("First").navigationBarTitleDisplayMode(mode) })
            host.tap(host.control(label: "Go")); host.advance(to: 2)
            return host.element(label: "Second")?.frame[3] ?? 0
        }
        #expect(height(.automatic) > 30 && height(.inline) < 30 && height(.automatic, .inline) < 30)
    }
    private struct Columns: View {
        @State var top = NavigationSplitViewColumn.detail
        var body: some View {
            NavigationSplitView(preferredCompactColumn: $top) { Button("Open") { top = .detail }.navigationTitle("Side") } detail: { Text("Main") }
        }
    }
    @Test func theAppChoosesTheColumn() {
        let host = phone(Columns())
        #expect(host.labels.contains("Main"))
        host.tap(host.control(label: "Side"))
        #expect(!host.labels.contains("Main"))
        host.tap(host.control(label: "Open"))
        #expect(host.labels.contains("Main"))
    }
    private struct Zoom: View {
        @Namespace var space
        @State var path = [Int]()
        var body: some View {
            NavigationStack(path: $path) {
                Button("Card") { path = [1] }.frame(width: 100, height: 80).matchedTransitionSource(id: 1, in: space)
                    .navigationDestination(for: Int.self) { Text("Big \($0)").navigationTransition(.zoom(sourceID: $0, in: space)) }
            }
        }
    }
    private func node(_ root: RenderNode, _ test: (RenderNode) -> Bool) -> RenderNode? {
        if test(root) { return root }
        for child in root.children { if let found = node(child, test) { return found } }
        return nil
    }
    @Test func aScreenGrowsOutOfItsSource() {
        let host = phone(Zoom())
        host.tap(host.control(label: "Card"))
        #expect(host.labels.contains("Big 1"))
        let screen = node(host.render()) { if case .zoom? = $0.transition?.insertion.first { return true }; return false }
        guard case .zoom(let start, let full, _)? = screen?.transition?.insertion.first else { Issue.record("no zoom"); return }
        #expect(start.size == CGSize(width: 100, height: 80) && full.size == host.size)
        #expect(node(host.render()) { $0.covered == [.dim(0.1)] } != nil)
    }
    @Test func rowsChangeWhileTheyScrollIntoSight() {
        let settings = ScrollTransitionConfiguration.interactive(timingCurve: .linear)
        #expect(settings.distance(from: 100, 50, in: 0, 400).0 == 0)
        #expect(settings.distance(from: 375, 50, in: 0, 400) == (0.5, .bottomTrailing))
        #expect(settings.distance(from: -50, 50, in: 0, 400) == (1, .topLeading))
        #expect(settings.threshold(.visible(0.5)).distance(from: 375, 50, in: 0, 400).0 == 0)
        let host = phone(ScrollView { VStack(spacing: 0) { ForEach(0..<30) { row in Text("Row \(row)").frame(height: 100).scrollTransition(.interactive(timingCurve: .linear)) { $0.opacity($1.isIdentity ? 1 : 0) } } } })
        var opacities: [Double] = []
        func collect(_ node: RenderNode) { if node.frame.height == 100, node.opacity > 0, node.opacity < 1 { opacities.append(node.opacity) }; node.children.forEach(collect) }
        collect(host.render())
        #expect(opacities.count == 1)
        // The curve runs while a row comes in, so that one more than half out of a slow start has nearly left.
        let shown = opacities.first ?? 0
        let eased = phone(ScrollView { VStack(spacing: 0) { ForEach(0..<30) { row in Text("Row \(row)").frame(height: 100).scrollTransition(.interactive(timingCurve: .easeIn)) { $0.opacity($1.isIdentity ? 1 : 0) } } } })
        opacities = []
        collect(eased.render())
        #expect(opacities.count == 1 && abs(opacities[0] - UnitCurve.easeIn.value(at: shown)) < 0.001)
    }
    private struct Commanded: App {
        init() {}
        var body: some Scene { WindowGroup { Text("Window") }.commands { CommandGroup(replacing: .newItem) { Button("New") {} }; CommandMenu("More") { Text("a") } } }
    }
    @Test func commandsAreNotShown() {
        let host = phone(rootView(of: Commanded()))
        #expect(host.labels == ["Window"])
    }
}
@MainActor @Suite struct PushedScreenTests {
    private struct Page: View {
        @State var count = 0
        @State var isOpen = false
        var body: some View {
            NavigationStack {
                VStack {
                    NavigationLink("Link") { VStack { Text("first \(count)"); Button("More") { count += 1 } } }
                    Button("Open") { isOpen = true }
                }
                .navigationDestination(isPresented: $isOpen) { VStack { Text("second \(count)"); Button("Again") { count += 1 } } }
            }
        }
    }
    @Test func aPushedScreenFollowsTheStateOfItsOpener() {
        let host = phone(Page())
        host.tap(host.control(label: "Link"))
        host.tap(host.control(label: "More")); host.tap(host.control(label: "More"))
        #expect(host.labels.contains("first 2"))
        host.tap(host.control(label: "Back"))
        host.tap(host.control(label: "Open")); host.tap(host.control(label: "Again"))
        #expect(host.labels.contains("second 3"))
    }
}
