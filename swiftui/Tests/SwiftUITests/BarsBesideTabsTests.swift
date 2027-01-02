import Testing
import Foundation
@_spi(Host) @testable import SwiftUI

/// The navigation bar shares its row with an iPad's tabs. Numbers from Apple's pictures of test app 24, page tabs-bars.
@MainActor struct BarsBesideTabsTests {
    private func pad(_ ios: Int, width: Double = 834, _ page: some View) -> ViewHost {
        var environment = EnvironmentValues()
        (environment.horizontalSizeClass, environment.verticalSizeClass, environment.systemVersion) = (.regular, .regular, ios)
        let h = ViewHost(size: CGSize(width: width, height: 1210), environment: environment, rootView: TabView {
            ForEach(["Home", "Library", "Radio", "Albums", "Songs"], id: \.self) { name in Tab(name, systemImage: "star") { NavigationStack { page } } }
        })
        h.update(); h.advance(to: 1)
        return h
    }
    private func hasField(_ h: ViewHost) -> Bool {
        func has(_ e: AccessibilityElement) -> Bool { e.role == "searchField" || e.children.contains(where: has) }
        return h.accessibilityElements().contains(where: has)
    }
    private struct Many: View {
        @State private var last = "none"
        var body: some View {
            Text("last \(last)").toolbar {
                ToolbarItemGroup(placement: .topBarLeading) { ForEach(["folder", "tray", "doc", "book", "bell", "tag"], id: \.self) { button($0) } }
                ToolbarItemGroup(placement: .topBarTrailing) { ForEach(["plus", "trash", "pencil", "flag", "star", "heart"], id: \.self) { button($0) } }
            }
        }
        private func button(_ name: String) -> some View { Button { last = name } label: { Label("do \(name)", systemImage: name) } }
    }
    @Test(arguments: [18, 27]) func buttonsWithoutRoomAreInAMenu(ios: Int) {
        let h = pad(ios, Many())
        #expect(h.labels.contains("do plus") && h.labels.contains("do trash") && !h.labels.contains("do pencil"), "\(h.labels)")
        // At the start iOS 27 leaves all of them out.
        #expect(h.labels.contains("do folder") == (ios < 26) && !h.labels.contains("do tag"))
        h.tap(h.element(label: "More")); h.advance(to: 3)
        #expect(h.labels.contains("do pencil") && h.labels.contains("do heart"), "\(h.labels)")
        h.tap(h.element(label: "do heart")); h.advance(to: 5)
        #expect(h.labels.contains("last heart"))
        let wide = pad(ios, width: 1210, Many())
        #expect(wide.labels.contains("do tag") && wide.labels.contains("do heart") && !wide.labels.contains("More"))
    }
    private final class Counter { var opened = 0 }
    private struct Opening: View {
        let counter: Counter
        @State private var isOpen = false
        var body: some View {
            Text("page").toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button("Info", systemImage: "info") { isOpen = true }.popover(isPresented: $isOpen) { Text("Tip").onAppear { counter.opened += 1 } }
                    ForEach(["trash", "pencil", "flag", "star", "heart"], id: \.self) { Button($0, systemImage: $0) {} }
                }
            }
        }
    }
    /// To find out how many buttons fit, the bar builds them several times.
    @Test(arguments: [18, 27]) func aPopoverOfACrowdedBarOpensOnce(ios: Int) {
        let counter = Counter(), h = pad(ios, Opening(counter: counter))
        h.tap(h.element(label: "Info")); h.advance(to: 3)
        #expect(h.labels.contains("Tip") && counter.opened == 1, "\(counter.opened)")
    }
    /// In a bar for an editor the title is at the start, and so is what an app puts in its place.
    @Test(arguments: [18, 27]) func anEditorsMainItemIsThereOnce(ios: Int) {
        let h = pad(ios, Text("page").toolbar { ToolbarItem(placement: .principal) { Text("middle") } }.toolbarRole(.editor).navigationBarTitleDisplayMode(.inline))
        #expect(h.labels.filter { $0 == "middle" }.count == 1, "\(h.labels)")
    }
    @Test(arguments: [18, 27]) func aMiddleItemIsBelowTheTabs(ios: Int) {
        let h = pad(ios, Text("page").navigationTitle("Small").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .principal) { Text("middle") } })
        let tab = h.element(label: "Radio")!.frame, middle = h.element(label: "middle")!.frame
        #expect(middle[1] > tab[1] + tab[3] && abs(middle[0] + middle[2] / 2 - 417) < 1, "\(tab) \(middle)")
    }
    /// The title of a first page doesn't show, that of a page after it does.
    @Test(arguments: [18, 27]) func smallTitlesOfFirstPagesDontShow(ios: Int) {
        let h = pad(ios, NavigationLink("open") { Text("next page").navigationTitle("Next") }.navigationTitle("First").navigationBarTitleDisplayMode(.inline))
        #expect(!h.labels.contains("First"))
        h.tap(h.element(label: "open")); h.advance(to: 4)
        let tab = h.element(label: "Radio")!.frame, title = h.element(label: "Next")?.frame ?? [0, 0, 0, 0]
        #expect(title[1] > tab[1] + tab[3], "\(h.labels) \(title)")
    }
    @Test(arguments: [18, 27]) func searchWithoutRoomIsASymbol(ios: Int) {
        struct Page: View { @State var text = ""; var body: some View { Text("page").navigationTitle("With search").navigationBarTitleDisplayMode(.inline).searchable(text: $text).toolbar { Button("Add", systemImage: "plus") {} } } }
        let h = pad(ios, Page())
        func field() -> Bool { hasField(h) }
        #expect(!field() && h.labels.contains("Add"))
        h.tap(h.element(label: "Search")); h.advance(to: 3)
        #expect(field())
        // The field takes the place of the tabs. iOS 27 shows nothing else, iOS 18 the title, the buttons and Cancel.
        #expect(!h.labels.contains("Radio") && h.labels.contains("Add") == (ios < 26) && h.labels.contains("With search") == (ios < 26), "\(h.labels)")
        let wide = pad(ios, width: 1210, Page())
        #expect(hasField(wide) && wide.labels.contains("Radio"))
        if ios < 26 { h.tap(h.element(label: "Cancel")); h.advance(to: 5); #expect(!field() && h.labels.contains("Radio")) }
    }
    /// The buttons in the middle of an editor page have no place there.
    @Test(arguments: [18, 27]) func editorButtonsAreInAMenu(ios: Int) {
        let h = pad(ios, Text("page").navigationTitle("Doc").navigationBarTitleDisplayMode(.inline).toolbarRole(.editor).toolbar { ToolbarItem(placement: .secondaryAction) { Button("Bold", systemImage: "bold") {} } })
        #expect(h.labels.contains("Doc") && h.labels.contains("More") && !h.labels.contains("Bold"), "\(h.labels)")
    }
}

/// What a small title is and does. Numbers from Apple's pictures of test app 24, page bars.
@MainActor struct TitleBarTests {
    private func host(_ ios: Int, isPad: Bool = true, _ page: some View) -> ViewHost {
        var environment = EnvironmentValues()
        (environment.horizontalSizeClass, environment.verticalSizeClass, environment.systemVersion) = (isPad ? .regular : .compact, .regular, ios)
        let h = ViewHost(size: isPad ? CGSize(width: 834, height: 1210) : CGSize(width: 393, height: 852), environment: environment, rootView: NavigationStack { page })
        h.update(); h.advance(to: 1)
        return h
    }
    /// An empty title needs no bar. Apple's pictures of page title-empty of test app 24: the first row is 35 points below the safe area.
    @Test(arguments: [18, 27], [true, false]) func anEmptyTitleHasNoBar(ios: Int, isPad: Bool) {
        func top(_ page: some View) -> Double { host(ios, isPad: isPad, page).element(label: "row")!.frame[1] }
        let list = List { Text("row") }
        let none = top(list), empty = top(list.navigationTitle("")), inline = top(list.navigationTitle("").navigationBarTitleDisplayMode(.inline))
        #expect(none == empty && none == inline && none < top(list.navigationTitle("Title").navigationBarTitleDisplayMode(.inline)), "\(none) \(empty) \(inline)")
    }
    private struct Editor: View {
        @State var name = "Report"
        var body: some View {
            Text("named \(name)").navigationTitle($name).navigationBarTitleDisplayMode(.inline).toolbarRole(.editor).toolbar {
                ToolbarItemGroup(placement: .secondaryAction) { ForEach(["bold", "italic", "underline"], id: \.self) { Button($0, systemImage: $0) {} } }
            }
        }
    }
    @Test func theTitleFurtherInsideStays() {
        let h = host(18, Text("page").navigationTitle("Inside").navigationTitle("Outside"))
        #expect(h.labels.contains("Inside") && !h.labels.contains("Outside"), "\(h.labels)")
    }
    @Test(arguments: [18, 27]) func anEditorsTitleIsAtTheStart(ios: Int) {
        let h = host(ios, Editor()), title = h.element(label: "Report, Actions Menu")?.frame ?? [0, 0, 0, 0]
        #expect(abs(title[0] - 20) < 0.5, "\(title) \(h.labels)")
        let middles = ["bold", "italic", "underline"].map { name in h.element(label: name).map { $0.frame[0] + $0.frame[2] / 2 } ?? 0 }
        #expect(abs(middles[1] - 417) < 1.5 && abs(middles[2] + middles[0] - 834) < 1.5 && middles[0] > 340, "\(middles)")
    }
    @Test(arguments: [18, 27], [false, true]) func aTitleIsRenamed(ios: Int, isPad: Bool) {
        let h = host(ios, isPad: isPad, Editor())
        h.tap(h.element(label: "Report, Actions Menu")); h.advance(to: 3)
        h.tap(h.element(label: "Rename")); h.advance(to: 5)
        #expect(h.type("s"), "\(h.labels)")
        h.type("\n"); h.advance(to: 6)
        #expect(h.labels.contains("named Reports") && h.labels.contains("Reports, Actions Menu"), "\(h.labels)")
    }
}
