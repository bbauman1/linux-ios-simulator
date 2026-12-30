@testable @_spi(Host) import SwiftUI
import Testing

/// Sideways rows long enough that only the part near the screen is built.
@MainActor @Suite struct LongRowTests {
    final class Log { var built = Set<Int>(); var proxy: ScrollViewProxy? }
    enum Kind: CaseIterable { case stack, spaced, grid, baseline }
    private struct Cell: View {
        let i: Int, log: Log
        var body: some View { let _ = log.built.insert(i); Text(verbatim: "Row \(i)").frame(width: 60 + CGFloat(i * 7 % 50), height: 40 + CGFloat(i % 3) * 10) }
    }
    private struct Long: View {
        let kind: Kind, log: Log
        var cells: some View { ForEach(0..<2000) { Cell(i: $0, log: log) } }
        var body: some View {
            ScrollViewReader { proxy in
                let _ = log.proxy = proxy
                VStack(spacing: 0) {
                    ScrollView(.horizontal) {
                        switch kind {
                        case .stack: LazyHStack(spacing: 0) { cells }
                        case .spaced: LazyHStack(alignment: .top) { cells }
                        case .grid: LazyHGrid(rows: [GridItem(.fixed(60)), GridItem(.fixed(60))], spacing: 5) { cells }
                        case .baseline: LazyHStack(alignment: .firstTextBaseline) { cells }
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Text("Below")
                    Spacer()
                }
            }
        }
    }
    private func middles(_ host: ViewHost) -> [Int: CGPoint] {
        var result: [Int: CGPoint] = [:]
        func visit(_ e: AccessibilityElement) {
            if let label = e.label, label.hasPrefix("Row "), let n = Int(label.dropFirst(4)) { result[n] = CGPoint(x: e.frame[0] + e.frame[2] / 2, y: e.frame[1] + e.frame[3] / 2) }
            e.children.forEach(visit)
        }
        host.accessibilityElements().forEach(visit)
        return result
    }
    @Test(arguments: Kind.allCases) func onlyThePartNearTheScreenIsBuilt(kind: Kind) {
        let log = Log(), host = phone(Long(kind: kind, log: log))
        host.update()
        #expect(kind == .baseline ? log.built.count == 2000 : log.built.count < 60)
        #expect(middles(host)[0] != nil && middles(host)[3] != nil)
        #expect(host.element(label: "Below") != nil)
        #expect(host.unsettledUpdates == 0)
    }
    @Test(arguments: [Kind.stack, .spaced, .grid]) func scrollingMovesByTheAskedDistance(kind: Kind) {
        let log = Log(), host = phone(Long(kind: kind, log: log))
        host.update()
        guard let y = middles(host)[1]?.y else { Issue.record("\(kind) \(host.labels.prefix(9)) \(log.built.count)"); return }
        log.proxy!.scrollTo(1000, anchor: .leading)
        host.update()
        #expect(middles(host)[1000] != nil)
        for _ in 0..<20 {
            let before = middles(host)
            host.scroll(at: CGPoint(x: 200, y: y), by: CGSize(width: 90, height: 0))
            let after = middles(host)
            #expect(!Set(before.keys).isDisjoint(with: after.keys))
            for (row, place) in before { if let now = after[row] { #expect(abs(now.x - place.x - 90) < 0.01 && abs(now.y - place.y) < 0.01, "\(row)") } }
        }
        #expect(log.built.count < 250)
        #expect(host.unsettledUpdates == 0)
    }
    @Test(arguments: [Kind.stack, .spaced, .grid]) func itLooksLikeARowThatIsBuiltAtOnce(kind: Kind) {
        let host = phone(Long(kind: kind, log: Log()))
        let places = middles(host)
        let few = phone(ScrollView(.horizontal) {
            let log = Log()
            switch kind {
            case .stack: LazyHStack(spacing: 0) { ForEach(0..<20) { Cell(i: $0, log: log) } }
            case .spaced: LazyHStack(alignment: .top) { ForEach(0..<20) { Cell(i: $0, log: log) } }
            default: LazyHGrid(rows: [GridItem(.fixed(60)), GridItem(.fixed(60))], spacing: 5) { ForEach(0..<20) { Cell(i: $0, log: log) } }
            }
        }.fixedSize(horizontal: false, vertical: true).frame(maxHeight: .infinity, alignment: .top))
        let others = middles(few)
        for i in 0..<4 { #expect(places[i] == others[i], "\(i)") }
    }
    @Test func theEndIsTheLastOne() {
        let log = Log(), host = phone(Long(kind: .spaced, log: log))
        host.update()
        log.proxy!.scrollTo(1999, anchor: .trailing)
        host.update()
        let x = middles(host)[1999]?.x
        host.scroll(at: CGPoint(x: 200, y: 90), by: CGSize(width: -3000, height: 0))
        #expect(x != nil && middles(host)[1999]?.x == x)
        #expect(log.built.count < 200)
    }
}
