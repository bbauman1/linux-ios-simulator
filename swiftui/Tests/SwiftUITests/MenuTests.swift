@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

@MainActor @Suite struct MenuTests {
    @Test func pickerMenu() {
        struct Content: View {
            @State var color = "Red"
            var body: some View { VStack { Text("Now \(color)"); Picker("Color", selection: $color) { ForEach(["Red", "Green", "Blue"], id: \.self) { Text($0) } } } }
        }
        let host = phone(Content())
        #expect(!host.labels.contains("Blue"))
        host.tap(host.control(label: "Red"))
        #expect(host.labels.contains("Blue"))
        #expect(host.tap(host.element(label: "Blue")))
        #expect(host.labels.contains("Now Blue") && !host.labels.contains("Green"))
    }

    @Test func menuRows() {
        struct Content: View {
            @State var log = "none"
            @State var isOn = false
            var body: some View {
                Text(log + (isOn ? " on" : ""))
                Menu("Options") {
                    Button("Copy") { log = "copied" }
                    Button("Old", role: .destructive) { log = "deleted" }.disabled(true)
                    Divider()
                    Toggle("Loud", isOn: $isOn)
                    Menu("More") { Button("Deep") { log = "deep" } }
                }
                .menuOrder(.fixed)  // it opens upwards from the lower half of the screen
            }
        }
        let host = phone(Content())
        func open() { host.tap(host.element(label: "Options")) }
        open()
        let copy = host.frame(label: "Copy")!, old = host.frame(label: "Old")!, loud = host.frame(label: "Loud")!
        #expect(abs(copy[3] - 43.67) < 0.01 && old[1] - copy[1] < 45 && abs(loud[1] - old[1] - 51.67) < 0.01)
        host.tap(host.element(label: "Copy"))
        #expect(host.labels.first == "copied" && !host.labels.contains("Loud"))
        open()
        host.tap(host.element(label: "Loud"))
        #expect(host.labels.first == "copied on")
        // A submenu opens without closing the menu.
        open()
        host.tap(host.element(label: "More"))
        host.tap(host.element(label: "Deep"))
        #expect(host.labels.first == "deep on" && !host.labels.contains("More"))
        // A tap outside only closes the menu.
        open()
        host.tap(at: CGPoint(x: 200, y: 850))
        #expect(host.labels == ["deep on", "Options"])
    }

    @Test func menusStayInTheSafeArea() {
        struct Content: View {
            var body: some View { VStack { Spacer(); HStack { Spacer(); Menu("Long") { ForEach(0..<40) { i in Button("Row \(i)") {} } } } } }
        }
        let host = phone(Content())
        host.tap(host.element(label: "Long"))
        let first = host.frame(label: "Row 0")!
        #expect(first[0] >= 0 && first[0] + first[2] <= 402 && first[1] >= 62)
        #expect(host.labels.filter { $0 == "Row 0" }.count == 1)
        #expect(host.scroll(at: CGPoint(x: first[0] + 50, y: 400), by: CGSize(width: 0, height: -2000)))
        #expect(host.frame(label: "Row 39")![1] < 840)
    }

    @Test func aSecondTextInAMenuIsSmaller() throws {
        for ios in [18, 27] {
            let host = phone(Menu("More") { ForEach(0..<2) { n in Button {} label: { Text("Title \(n)"); Text("Detail \(n)") } } }, ios: ios)
            host.tap(host.element(label: "More"))
            func size(_ n: RenderNode, _ text: String) -> CGFloat? {
                if case .text(let t) = n.content, t.string == text { return t.runs.first?.font.size }
                return n.children.lazy.compactMap { size($0, text) }.first
            }
            let tree = host.render()
            #expect(size(tree, "Title 1") == 17 && size(tree, "Detail 1") == 13)
        }
    }
    @Test func thePageBehindAHeldViewGoesByTheSchemeOfTheApp() {
        let host = phone(Text("Hold").contextMenu { Button("Rename") {} }.preferredColorScheme(.dark), ios: 27)
        let frame = host.frame(label: "Hold")!
        #expect(host.longPress(at: CGPoint(x: frame[0] + 5, y: frame[1] + 5)))
        func isDimmed(_ n: RenderNode) -> Bool {
            if case .shape(_, .color(let c), _) = n.content, c.red == 0, c.green == 0, c.blue == 0, abs(c.opacity - 0.48) < 0.01 { return true }
            return n.children.contains(where: isDimmed)
        }
        #expect(isDimmed(host.render()))
    }
    @Test func contextMenuOpensOnLongPress() {
        struct Content: View {
            @State var text = "Hold"
            var body: some View { Text(text).contextMenu { Button("Rename") { text = "Renamed" } } }
        }
        let host = phone(Content())
        let frame = host.frame(label: "Hold")!
        #expect(host.longPress(at: CGPoint(x: frame[0] + 5, y: frame[1] + 5)))
        host.tap(host.element(label: "Rename"))
        #expect(host.labels == ["Renamed"])
    }
    @available(*, deprecated) @Test func contextMenuMadeApartFromItsView() {
        let menu = ContextMenu { Button("Rename") {} }
        let host = phone(VStack { Text("Hold").contextMenu(menu); Text("None").contextMenu(nil as ContextMenu<Button<Text>>?) })
        let frame = host.frame(label: "Hold")!
        #expect(host.longPress(at: CGPoint(x: frame[0] + 5, y: frame[1] + 5)))
        #expect(host.labels.contains("Rename"))
    }
    @Test func longBackTitlesMakeRoomForTheTitle() {
        struct Page: View {
            let first: String, second: String
            var body: some View { NavigationStack { List { NavigationLink("Go") { Text("Inside").navigationTitle(second).navigationBarTitleDisplayMode(.inline) } }.navigationTitle(first) } }
        }
        func open(_ first: String, _ second: String) -> ViewHost { let h = phone(Page(first: first, second: second), ios: 18); h.tap(h.control(label: "Go")); h.advance(to: 5); return h }
        // The title stays in the middle, next to the whole back title, to "Back" and to the arrow alone.
        for (first, second, width) in [("One", "Two", 50.0...70), ("A title of twenty-six chars", "Fifteen letters", 50...70), ("A title of twenty-six chars", "One of many, many, many letters", 15...35)] {
            let h = open(first, second), title = h.element(label: second)!.frame, back = h.control(label: first)!.frame
            #expect(abs(title[0] + title[2] / 2 - 201) < 0.01)
            #expect(width.contains(back[2]))
        }
    }
    @Test func aContextMenuLiftsTheWholeListRow() {
        let host = phone(List { HStack { Text("Hold").contextMenu { Button("Rename") {} } }; Text("Other") }, ios: 18)
        let frame = host.frame(label: "Hold")!
        // Holding the far end of the row works too.
        #expect(host.longPress(at: CGPoint(x: 340, y: frame[1] + 5)))
        func lifted(_ node: RenderNode) -> [RenderNode] { (node.shadow != nil && !node.allowsHitTesting ? [node] : []) + node.children.flatMap(lifted) }
        let found = lifted(host.render())
        #expect(found.count == 1 && found[0].frame.width > 340 && found[0].frame.height >= 44 && found[0].clip != nil)
        host.tap(host.element(label: "Rename"))
        #expect(host.labels.contains("Other") && !host.labels.contains("Rename"))
    }
    @Test func contextMenuShowsAPreviewOfTheAppsOwn() {
        let host = phone(Text("Hold").contextMenu { Button("Rename") {} } preview: { Color.red.frame(width: 200, height: 120) })
        let frame = host.frame(label: "Hold")!
        #expect(host.longPress(at: CGPoint(x: frame[0] + 5, y: frame[1] + 5)))
        func reds(_ node: RenderNode, _ origin: CGPoint) -> [CGRect] {
            let at = CGPoint(x: origin.x + node.frame.minX, y: origin.y + node.frame.minY)
            var own: [CGRect] = []
            if case .shape(_, .color(let color), _) = node.content, color.red > 0.9, color.green < 0.4 { own = [CGRect(origin: at, size: node.frame.size)] }
            return node.children.reduce(own) { $0 + reds($1, at) }
        }
        let found = reds(host.render(), .zero), row = host.frame(label: "Rename")!
        #expect(found.count == 1 && found[0].size == CGSize(width: 200, height: 120) && abs(found[0].midX - 201) < 1)
        #expect(row[1] >= Double(found[0].maxY) || row[1] + row[3] <= Double(found[0].minY))
    }
    @Test func aMenuWithoutRowsShowsItsPreview() {
        let host = phone(Text("Hold").contextMenu { EmptyView() } preview: { Color.red.frame(width: 200, height: 120) })
        let frame = host.frame(label: "Hold")!
        #expect(host.longPress(at: CGPoint(x: frame[0] + 5, y: frame[1] + 5)))
        func sizes(_ node: RenderNode) -> [CGSize] { [node.frame.size] + node.children.flatMap(sizes) }
        #expect(sizes(host.render()).contains(CGSize(width: 200, height: 120)))
    }
}

extension ViewHost {
    /// The month that an open calendar shows.
    fileprivate var month: String? { element(label: "Month")?.value }
}
@MainActor @Suite struct DatePickerTests {
    private static var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    private static func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 9, _ min: Int = 41) -> Date { calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))! }
    private final class Box { var date: Date; init(_ date: Date) { self.date = date } }
    private struct Content: View {
        let box: Box, range: ClosedRange<Date>
        @State var date: Date
        init(_ box: Box, _ range: ClosedRange<Date> = .distantPast ... .distantFuture) { (self.box, self.range) = (box, range); _date = State(initialValue: box.date) }
        var body: some View {
            DatePicker("When", selection: $date, in: range).onChange(of: date) { box.date = $1 }
                .environment(\.timeZone, TimeZone(identifier: "UTC")!).environment(\.locale, Locale(identifier: "en_US")).environment(\.calendar, DatePickerTests.calendar)
        }
    }

    @Test func calendarChoosesADayAndKeepsTheTime() {
        let box = Box(Self.date(2026, 1, 31)), host = phone(Content(box))
        #expect(host.tap(host.element(label: "Jan 31, 2026")))
        #expect(host.month == "January 2026")
        // January 1, 2026 is a Thursday, the fifth column.
        let first = host.frame(label: "Thursday, January 1")!, fourth = host.frame(label: "Sunday, January 4")!
        // Five weeks share the height that Apple gives the pop-up's days.
        #expect(first[0] > fourth[0] && abs(fourth[1] - first[1] - 45.67) < 0.34)
        host.tap(host.element(label: "Next Month"))
        host.tap(host.element(label: "Saturday, February 14"))
        #expect(box.date == Self.date(2026, 2, 14))
        // The calendar stays open until a tap outside.
        #expect(host.month == "February 2026")
        host.tap(at: CGPoint(x: 200, y: 850))
        #expect(host.month == nil && host.labels.contains("Feb 14, 2026"))
    }

    @Test func calendarStaysInItsRange() {
        let box = Box(Self.date(2026, 1, 15)), host = phone(Content(box, Self.date(2026, 1, 10)...Self.date(2026, 1, 20)))
        host.tap(host.element(label: "Jan 15, 2026"))
        #expect(host.element(label: "Next Month")?.enabled == false)
        host.tap(host.element(label: "Friday, January 9"))
        #expect(box.date == Self.date(2026, 1, 15))
        host.tap(host.element(label: "Tuesday, January 20"))
        #expect(box.date == Self.date(2026, 1, 20))
    }

    @Test func timeWheels() async throws {
        let box = Box(Self.date(2026, 1, 31)), host = phone(Content(box))
        let label = host.labels.first { $0.contains("AM") }!
        host.tap(host.element(label: label))
        func turn(_ name: String, _ rows: CGFloat) {
            let f = host.frame(label: name)!
            #expect(host.scroll(at: CGPoint(x: f[0] + f[2] / 2, y: f[1] + f[3] / 2), by: CGSize(width: 0, height: -32 * rows / 1.79), isFlick: true))
        }
        turn("Hour", 1)
        // The date changes once the wheel rests.
        #expect(box.date == Self.date(2026, 1, 31))
        func wait(_ date: Date) async throws { for _ in 0..<60 where box.date != date { try await Task.sleep(nanoseconds: 50_000_000); host.render() }; #expect(box.date == date) }
        try await wait(Self.date(2026, 1, 31, 10, 41))
        turn("Minute", 20)
        try await wait(Self.date(2026, 1, 31, 10, 1))
        turn("AM/PM", 5)
        try await wait(Self.date(2026, 1, 31, 22, 1))
    }

    @Test func shorterMonthsKeepTheDayValid() {
        let dates = DateFormats(calendar: Self.calendar, locale: Locale(identifier: "en_US"), timeZone: TimeZone(identifier: "UTC")!)
        #expect(dates.changing(Self.date(2026, 1, 31), month: 2) == Self.date(2026, 2, 28))
        #expect(dates.dateOrder == ["M", "d", "y"] && dates.uses12Hours)
        #expect(DateFormats(calendar: Self.calendar, locale: Locale(identifier: "de_DE"), timeZone: .gmt).dateOrder == ["d", "M", "y"])
    }
}
@MainActor @Suite struct MenuGroupTests {
    /// Measured on iOS 27.2 with a button at 20 points.
    @Test func aMenuAtTheLeftSideKeepsItsMargin() {
        let host = window(HStack { Menu { Button("Row") {} } label: { Text("M").frame(width: 44, height: 44) }; Spacer() }.padding(.leading, 20))
        open(host, "M")
        #expect(abs((host.element(label: "Row")?.frame[0] ?? 0) - 16) < 0.5)
    }
    /// Measured on iOS 27.2 (page glass-menus, the card).
    @Test func aMenuFurtherInStartsWithItsButton() {
        let host = window(HStack { Menu { Button("Row") {} } label: { Text("M").frame(width: 37, height: 20) }; Spacer() }.padding(.leading, 36))
        open(host, "M")
        #expect(abs((host.element(label: "Row")?.frame[0] ?? 0) - 36) < 0.5)
    }
    private func window(_ view: some View) -> ViewHost { let host = phone(view, ios: 27); _ = host.render(); return host }
    private func open(_ host: ViewHost, _ label: String) { host.tap(host.element(label: label)); for t in 1...40 { host.advance(to: Double(t) / 10); _ = host.render() } }
    @Test func linesSetPickersApart() {
        let host = window(Menu("Sort") {
            Button("Reset") {}
            Picker("Order", selection: .constant(1)) { Text("New").tag(1); Text("Old").tag(2) }.pickerStyle(.inline)
            Picker("Kind", selection: .constant(1)) { Text("All").tag(1); Text("Some").tag(2) }.pickerStyle(.inline)
            Picker("Size", selection: .constant(1)) { Text("Big").tag(1); Text("Small").tag(2) }.pickerStyle(.menu)
        })
        open(host, "Sort")
        let tops = ["Reset", "New", "Old", "All", "Some", "Size"].compactMap { host.frame(label: $0)?[1] }
        #expect(tops.count == 6 && host.frame(label: "Big") == nil)
        guard tops.count == 6 else { return }
        let steps = zip(tops.dropFirst(), tops).map { abs($0 - $1) }, row = steps[1]
        #expect(steps[3] == row && [steps[0], steps[2], steps[4]].allSatisfy { $0 > row + 10 })
    }
    private struct Nested: View {
        let n: Int
        @State var next = false
        var body: some View { VStack { Text("Sheet \(n)"); Button("Open \(n + 1)") { next = true }; Spacer() }.sheet(isPresented: $next) { Nested(n: n + 1) } }
    }
    @Test func aSheetOverASheetBeginsLower() {
        do {
            let host = phone(Nested(n: 0), ios: 27); _ = host.render()
            open(host, "Open 1"); guard let first = host.frame(label: "Sheet 1") else { Issue.record("no sheet"); return }
            open(host, "Open 2"); guard let second = host.frame(label: "Sheet 2") else { Issue.record("no second sheet"); return }
            #expect(abs(second[1] - first[1] - 10) < 0.5)
            open(host, "Open 3"); #expect(host.frame(label: "Sheet 3")?[1] == second[1])
        }
    }
    private struct Asks: View {
        let title: String
        @State var isShown = false
        var body: some View { Button("Ask") { isShown = true }.alert("Really?", isPresented: $isShown) { Button(title) {}; Button("OK", role: .cancel) {} } }
    }
    @Test func longTitlesStackTheButtonsOfAnAlert() {
        for (title, stacks) in [("Go", false), ("Manage on the website", true)] {
            let host = window(Asks(title: title))
            open(host, "Ask")
            guard let go = host.frame(label: title), let ok = host.frame(label: "OK") else { Issue.record("no buttons"); continue }
            if stacks { #expect(go[1] + 48 < ok[1]) } else { #expect(abs(go[1] - ok[1]) < 1 && ok[0] < go[0]) }
        }
    }
}
extension ViewHost { func frame(label: String) -> [Double]? { element(label: label)?.frame } }
