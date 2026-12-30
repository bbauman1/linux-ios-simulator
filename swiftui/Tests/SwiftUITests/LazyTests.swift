@testable @_spi(Host) import SwiftUI
import Testing

@MainActor @Suite struct LazyTests {
    final class Log { var appeared: [Int] = [], left: [Int] = [], started: [Int] = [], initial: [Int] = [] }
    enum Kind: CaseIterable { case list, stack, grid }
    private struct Rows: View {
        let kind: Kind, log: Log
        var rows: some View {
            ForEach(0..<100) { i in
                Text("Row \(i)").frame(height: 44)
                    .onAppear { log.appeared.append(i) }
                    .onDisappear { log.left.append(i) }
                    .onChange(of: i, initial: true) { log.initial.append(i) }
            }
        }
        var body: some View {
            switch kind {
            case .list: List { rows }
            case .stack: ScrollView { LazyVStack { rows } }
            case .grid: ScrollView { LazyVGrid(columns: [GridItem()]) { rows } }
            }
        }
    }
    @Test(arguments: Kind.allCases) func rowsAppearWhenTheyComeNear(kind: Kind) {
        let log = Log(), host = phone(Rows(kind: kind, log: log))
        host.update()
        #expect(log.appeared.contains(0) && !log.appeared.contains(60) && !log.appeared.contains(99))
        #expect(Set(log.initial) == Set(log.appeared))
        #expect(host.labels.contains("Row 0") && !host.labels.contains("Row 99"))
        for _ in 0..<20 { host.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: -400)) }
        #expect(log.appeared.contains(99) && log.left.contains(0) && !log.left.contains(99))
        #expect(host.labels.contains("Row 99") && !host.labels.contains("Row 0"))
        let initial = log.initial.count
        for _ in 0..<20 { host.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: 400)) }
        #expect(log.appeared.filter { $0 == 0 }.count == 2)
        #expect(log.initial.count == initial)
    }
    private struct Plain: View {
        let log: Log
        var body: some View { ScrollView { VStack { ForEach(0..<100) { i in Text("Row \(i)").frame(height: 44).onAppear { log.appeared.append(i) } } } } }
    }
    @Test func rowsOfAPlainStackAllAppear() {
        let log = Log(), host = phone(Plain(log: log))
        host.update()
        #expect(log.appeared.count == 100 && host.labels.contains("Row 99"))
    }
    private struct Pages: View {
        @State var count = 30
        let log: Log
        var body: some View {
            List(0..<count, id: \.self) { i in Text("Row \(i)").onAppear { if i == count - 1 { log.started.append(count); count += 30 } } }
        }
    }
    @Test func pagesLoadOneAtATime() {
        let log = Log(), host = phone(Pages(log: log))
        host.update()
        #expect(log.started.isEmpty)
        for _ in 0..<2 { host.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: -400)) }
        #expect(log.started == [30])
    }
    private struct Kept: View {
        struct Row: View { @State var n = 0; let i: Int; var body: some View { Button("Row \(i) is \(n)") { n += 1 }.frame(height: 44) } }
        var body: some View { ScrollView { LazyVStack { ForEach(0..<100) { Row(i: $0) } } } }
    }
    @Test func stateOutlivesLeaving() {
        let host = phone(Kept())
        host.update()
        host.tap(host.control(label: "Row 0 is 0"))
        for step in [-400.0, 400] { for _ in 0..<20 { host.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: step)) } }
        #expect(host.labels.contains("Row 0 is 1"))
    }
    private struct Shuffled: View {
        @State var isFlipped = false
        var body: some View {
            VStack {
                Button("Flip") { withAnimation { isFlipped.toggle() } }
                ScrollView { LazyVStack(spacing: 0) { ForEach(isFlipped ? Array((0..<100).reversed()) : Array(0..<100), id: \.self) { Text("Row \($0)").frame(height: 44) } } }
            }
        }
    }
    @Test func rowsThatMoveAwayStayWhileTheyMove() {
        let host = phone(Shuffled())
        host.update()
        host.tap(host.control(label: "Flip"))
        #expect(host.labels.contains("Row 0") && host.labels.contains("Row 99"))
    }
    private struct Titled: View {
        struct Rows: View { static var count = 0; var body: some View { let _ = (Rows.count += 1); ForEach(0..<50) { Text("Row \($0)").frame(height: 44) } } }
        var body: some View {
            NavigationStack {
                ScrollView {
                    GeometryReader { proxy in Color.red.navigationTitle(proxy.frame(in: .global).minY < 0 ? "Past" : "Top") }.frame(height: 50)
                    VStack { Rows() }
                }.navigationBarTitleDisplayMode(.inline)
            }
        }
    }
    @Test func scrollingOnlyMovesThings() {
        let host = phone(Titled())
        host.update()
        let count = Titled.Rows.count
        #expect(host.labels.contains("Top"))
        host.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: -400))
        #expect(host.labels.contains("Past") && !host.labels.contains("Top"))
        #expect(Titled.Rows.count == count)
    }
    final class Jump { var proxy: ScrollViewProxy? }
    private struct Sideways: View {
        let jump: Jump
        var body: some View {
            ScrollViewReader { proxy in
                let _ = jump.proxy = proxy
                ScrollView(.horizontal) { HStack(spacing: 0) { ForEach(0..<100) { Text(verbatim: "Row \($0)").frame(width: 100) } } }
            }
        }
    }
    @Test(arguments: [LayoutDirection.leftToRight, .rightToLeft]) func scrollToWorksSideways(direction: LayoutDirection) {
        let jump = Jump(), host = phone(Sideways(jump: jump).environment(\.layoutDirection, direction))
        host.update()
        func middle(_ label: String) -> CGFloat? {
            func find(_ e: AccessibilityElement) -> CGFloat? { e.label == label ? e.frame[0] + e.frame[2] / 2 : e.children.lazy.compactMap(find).first }
            return host.accessibilityElements().lazy.compactMap(find).first
        }
        for row in [50, 7, 90] {
            jump.proxy!.scrollTo(row, anchor: .center)
            host.update()
            #expect(abs(middle("Row \(row)")! - 201) < 0.5)
        }
        // Without an anchor, only as far as it takes.
        jump.proxy!.scrollTo(80)
        host.update()
        #expect(abs(middle("Row 80")! - (direction == .leftToRight ? 50 : 352)) < 0.5)
        jump.proxy!.scrollTo(99, anchor: .center)
        host.update()
        #expect(abs(middle("Row 99")! - (direction == .leftToRight ? 352 : 50)) < 0.5)
    }

    private final class Token {}
    private struct Closable: View {
        let token: () -> Token
        @State var isOpen = true
        var body: some View {
            VStack {
                Button("Close") { isOpen = false }
                if isOpen { Long(token: token()) }
            }
        }
        struct Long: View {
            let token: Token
            var body: some View { ScrollView { LazyVStack { ForEach(0..<100) { [token] i in Text(verbatim: "Row \(i)").frame(height: 44).onTapGesture { _ = token } } } } }
        }
    }
    @Test func aClosedListIsFreed() {
        weak var token: Token?
        let host = phone(Closable { let new = Token(); token = new; return new })
        host.update()
        host.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: -400))
        #expect(token != nil && host.labels.contains("Row 5"))
        host.tap(host.control(label: "Close"))
        for _ in 0..<3 { host.update() }
        #expect(!host.labels.contains("Row 5"))
        #expect(token == nil)
    }
    /// All rows are 40 high, but there is no space around the spacers.
    private struct Uneven: View {
        let isLazy: Bool
        @ViewBuilder var rows: some View {
            ForEach(0..<60) { i in
                if i % 4 == 3 { Spacer(minLength: 40) } else { Text(verbatim: "Row \(i)").frame(height: 40) }
            }
        }
        var body: some View { ScrollView { if isLazy { LazyVStack { rows } } else { VStack { rows } } } }
    }
    @Test func rowsWithOtherSpaceAroundThemMoveTheNextOnes() {
        let lazy = phone(Uneven(isLazy: true)), plain = phone(Uneven(isLazy: false))
        func top(_ host: ViewHost, _ label: String) -> Double? { host.element(label: label)?.frame[1] }
        lazy.update(); plain.update()
        for row in [0, 2, 4, 6, 8, 10] {
            #expect(top(plain, "Row \(row)") != nil)
            #expect(top(lazy, "Row \(row)") == top(plain, "Row \(row)"))
        }
    }

    private struct Sections: View {
        let jump: Jump
        var body: some View {
            ScrollViewReader { proxy in
                let _ = jump.proxy = proxy
                ScrollView {
                    LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) {
                        ForEach(0..<3) { section in
                            Section { ForEach(section * 100..<section * 100 + 100) { Text(verbatim: "Row \($0)").frame(height: 44) } } header: { Text(verbatim: "Header \(section)").frame(height: 30) }
                        }
                    }
                }
            }
        }
    }
    @Test func headersLeaveWithSectionsThatWereJumpedOver() {
        let jump = Jump(), host = phone(Sections(jump: jump))
        host.update()
        func top(_ section: Int) -> Double? { host.element(label: "Header \(section)")?.frame[1] }
        let pinned = top(0)!
        host.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: -400))
        #expect(top(0) == pinned)
        for (row, section) in [(250, 2), (150, 1), (50, 0), (299, 2)] {
            jump.proxy!.scrollTo(row, anchor: .center)
            host.update()
            #expect(host.labels.contains("Row \(row)"))
            #expect(top(section) == pinned)
            for other in 0..<3 where other < section { #expect(top(other).map { $0 < pinned - 29 } ?? true, "header \(other) at row \(row)") }
            for other in 0..<3 where other > section { #expect(top(other).map { $0 > pinned + 29 } ?? true, "header \(other) at row \(row)") }
        }
    }
}
