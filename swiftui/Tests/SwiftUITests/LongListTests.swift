@testable @_spi(Host) import SwiftUI
import Testing

/// Lists long enough that only the rows near the screen are built.
@MainActor @Suite struct LongListTests {
    final class Log { var built = Set<Int>(); var proxy: ScrollViewProxy? }
    enum Kind: CaseIterable { case list, stack, grid, pinned, plainSections }
    private struct Row: View {
        let i: Int, log: Log
        var body: some View { let _ = log.built.insert(i); Text(verbatim: "Row \(i)").frame(height: height(i)) }
    }
    nonisolated static func height(_ i: Int) -> CGFloat { 30 + CGFloat(i * 7 % 50) }
    private struct Long: View {
        let kind: Kind, log: Log
        var rows: some View { ForEach(0..<2000) { Row(i: $0, log: log) } }
        var body: some View {
            ScrollViewReader { proxy in
                let _ = log.proxy = proxy
                switch kind {
                case .list: List { rows }
                case .stack: ScrollView { LazyVStack(spacing: 0) { rows } }
                case .grid: ScrollView { LazyVGrid(columns: [GridItem()], spacing: 0) { rows } }
                case .pinned: ScrollView { LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) { Section { rows } header: { Text("Header").frame(height: 30) } } }
                case .plainSections: List { Section("Header") { rows } }.listStyle(.plain)
                }
            }
        }
    }
    @Test(arguments: Kind.allCases) func onlyRowsNearTheScreenAreBuilt(kind: Kind) {
        let log = Log(), host = phone(Long(kind: kind, log: log))
        host.update()
        #expect(log.built.count < 60 && log.built.contains(0))
        host.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: -400))
        #expect(log.built.count < 90)
        #expect(host.unsettledUpdates == 0)
    }
    @Test(arguments: Kind.allCases) func scrollingMovesByTheAskedDistance(kind: Kind) {
        let log = Log(), host = phone(Long(kind: kind, log: log))
        host.update()
        // To rows with only assumed heights above them, then back up.
        log.proxy!.scrollTo(1000, anchor: .top)
        host.update()
        for _ in 0..<30 {
            let before = host.rows()
            host.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: 90))
            let after = host.rows()
            #expect(!Set(before.keys).isDisjoint(with: after.keys))
            for (row, y) in before { if let now = after[row] { #expect(abs(now - y - 90) < 0.01, "\(row)") } }
        }
        #expect(log.built.count < 250)
        #expect(host.unsettledUpdates == 0)
    }
    @Test(arguments: Kind.allCases) func scrollToFindsRowsThatAreNotBuilt(kind: Kind) {
        let log = Log(), host = phone(Long(kind: kind, log: log))
        host.update()
        for row in [1500, 40, 1999, 700, 0] {
            log.proxy!.scrollTo(row, anchor: .center)
            host.update()
            let y = host.rows()[row]
            #expect(y != nil, "\(row), drawn \(host.rows().keys.sorted())")
            if let y, row > 100, row < 1900 { #expect(abs(y - 422) < 60, "\(row) at \(y)") }
        }
        #expect(log.built.count < 400)
    }
    /// SwiftUI numbers its own views too, and those numbers aren't an app's ids.
    @Test(arguments: [60, 500]) func scrollToGoesToEachRow(count: Int) {
        struct Rows: View {
            let count: Int, log: Log
            var body: some View { ScrollViewReader { proxy in let _ = log.proxy = proxy; List(0..<count, id: \.self) { Text(verbatim: "Row \($0)") } } }
        }
        let log = Log(), host = phone(Rows(count: count, log: log))
        host.update()
        for row in stride(from: 1, to: min(count - 20, 300), by: 4) {
            // From the top each time, where the numbers of the rows in sight are a little above those ids.
            log.proxy!.scrollTo(0, anchor: .top)
            host.update()
            log.proxy!.scrollTo(row, anchor: .top)
            host.update()
            let y = host.rows()[row]
            #expect(y != nil && abs(y! - 84) < 30, "\(row) at \(y ?? -1)")
        }
    }
    @Test func scrollToFindsTheOutermostOfSeveralViewsWithAnId() {
        let log = Log(), host = phone(ScrollViewReader { proxy in
            let _ = log.proxy = proxy
            ScrollView { VStack(spacing: 0) {
                ForEach(0..<3) { page in VStack(spacing: 0) { ForEach(0..<2) { Text(verbatim: "\(page).\($0)").frame(height: 300) } }.id(page) }
            } }
        })
        host.update()
        log.proxy!.scrollTo(1, anchor: .top)
        host.update()
        let area = host.element(label: "1.0")?.frame
        #expect(area.map { $0[1] > 0 && $0[1] < 300 } == true, "\(String(describing: area))")
    }
    @Test(arguments: Kind.allCases) func theEndIsTheLastRow(kind: Kind) {
        let log = Log(), host = phone(Long(kind: kind, log: log))
        host.update()
        log.proxy!.scrollTo(1999, anchor: .bottom)
        host.update()
        let y = host.rows()[1999]
        host.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: -3000))
        let end = host.rows()[1999]
        #expect(y != nil && end != nil, "\(host.rows().keys.sorted())")
        if let y, let end { #expect(abs(y - end) < 60) }
    }
    private struct Odd: View {
        @State var all = Array(0..<300)
        let log: Log
        var body: some View {
            VStack {
                Button("Remove") { withAnimation { _ = all.removeFirst() } }
                Button("Add") { all.insert(-1, at: 0) }
                List { ForEach(all, id: \.self) { i in if i % 5 != 4 { Row(i: i, log: log) } }.onDelete { all.remove(atOffsets: $0) } }
            }
        }
    }
    @Test func rowsThatAreMissingLeaveNoGap() {
        let host = phone(Odd(log: Log()))
        host.update()
        let rows = host.rows()
        #expect(rows[3] != nil && rows[4] == nil && rows[5] != nil)
        #expect(rows[5]! - rows[3]! < 100)
        host.tap(host.control(label: "Remove"))
        #expect(host.rows()[0] == nil && host.rows()[1] != nil)
        host.tap(host.control(label: "Add"))
        #expect(host.rows()[-1] != nil)
    }
    private struct Counters: View {
        struct Cell: View { @State var n = 0; let i: Int; var body: some View { Button("Cell \(i) is \(n)") { n += 1 }.frame(height: 40) } }
        @State var step = 0
        var body: some View { List { Button("Step \(step)") { step += 1 }; ForEach(0..<500) { Cell(i: $0) } } }
    }
    /// Stacks ask their children for their smallest, largest and ideal size.
    @Test func askingForSizesBuildsNothingMore() {
        let log = Log()
        let host = phone(VStack { HStack { Text("Title"); Spacer() }; HStack { Long(kind: .list, log: log); Text("Side") }; Long(kind: .stack, log: log) })
        host.update()
        _ = host.sizeThatFits()
        _ = host.sizeThatFits(width: .infinity)
        #expect(log.built.count < 60)
    }
    @Test func stateAndUpdatesReachTheRows() {
        let host = phone(Counters())
        host.update()
        host.tap(host.control(label: "Cell 1 is 0"))
        host.tap(host.control(label: "Cell 1 is 1"))
        host.tap(host.control(label: "Step 0"))
        #expect(host.labels.contains("Cell 1 is 2") && host.labels.contains("Step 1"))
    }
}
@MainActor extension ViewHost {
    /// The middle of each row that is drawn, by its number.
    func rows() -> [Int: CGFloat] {
        var result: [Int: CGFloat] = [:]
        func visit(_ e: AccessibilityElement) {
            if let label = e.label, label.hasPrefix("Row "), let n = Int(label.dropFirst(4)) { result[n] = e.frame[1] + e.frame[3] / 2 }
            e.children.forEach(visit)
        }
        accessibilityElements().forEach(visit)
        return result
    }
}
