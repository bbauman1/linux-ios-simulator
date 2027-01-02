@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

/// A modifier on several views at once applies to each, so each has a background and an overlay of its own.
@MainActor struct GroupDecorationTests {
    private final class Log { var values: [Int] = [], bodies = 0 }
    private struct Rows: View {
        let log: Log
        @State private var tall = 0
        var body: some View {
            let _ = log.bodies += 1
            VStack(spacing: 0) {
                Group { Color.red.frame(height: 20); Color.blue.frame(height: 50); if tall > 0 { Color.green.frame(height: 70) } }
                    .onGeometryChange(for: Int.self) { Int($0.size.height) } action: { log.values.append($0); tall = $0 }
            }
        }
    }
    @Test func geometryOfEachViewIsToldOnce() {
        let log = Log()
        let host = ViewHost(size: CGSize(width: 300, height: 400), rootView: Rows(log: log))
        for _ in 0..<3 { _ = host.render() }
        #expect(log.values.sorted() == [20, 50, 70])
        #expect(log.bodies < 6)
    }
}
