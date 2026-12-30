import Combine
import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

extension UserDefaults { fileprivate var level: Int { integer(forKey: "level") } }

@MainActor @Suite struct InlineImageTests {
    @Test func imagesTakeRoomInsideText() {
        func width(_ text: Text) -> CGFloat {
            var width: CGFloat = 0
            let host = ViewHost(size: CGSize(width: 390, height: 844), rootView: text.fixedSize().onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 })
            host.update()
            return width
        }
        #expect(width(Text("Hi \(Image(systemName: "lock.fill")) you")) > width(Text("Hi  you")) + 5)
        #expect(width(Text("Hi") + Text(Image(systemName: "lock.fill"))) > width(Text("Hi")) + 5)
        #expect(width(Text("Hi \(Image("missing"))")) == width(Text("Hi ")))
    }
}
#if canImport(FoundationAdditions)
@MainActor @Suite struct SettingsTests {
    @Test func publisherFollowsASetting() {
        let store = UserDefaults(suiteName: "publisher-\(UUID())")!
        var seen: [Int] = []
        let watch = store.publisher(for: \.level).sink { seen.append($0) }
        store.set(3, forKey: "level"); store.set(3, forKey: "level"); store.set("x", forKey: "other"); store.set(4, forKey: "level")
        #expect(seen == [0, 3, 4])
        watch.cancel()
        store.set(5, forKey: "level")
        #expect(seen == [0, 3, 4])
    }
    @Test func viewsFollowSettingsChangedElsewhere() {
        struct Level: View {
            @AppStorage var level: Int
            let seen: (Int) -> Void
            var body: some View { let _ = seen(level); Text("Level \(level)") }
        }
        let store = UserDefaults(suiteName: "storage-\(UUID())")!
        var seen: [Int] = []
        let host = ViewHost(size: CGSize(width: 390, height: 844), rootView: Level(level: AppStorage(wrappedValue: 1, "level", store: store)) { seen.append($0) })
        host.update()
        store.set(7, forKey: "level"); host.update()
        store.set("x", forKey: "other"); host.update()
        #expect(seen == [1, 7])
    }
}
#endif
@MainActor @Suite struct MeshTests {
    private let black = Color(red: 0, green: 0, blue: 0), white = Color(red: 1, green: 1, blue: 1)
    // The engine draws it: see `mesh` in rendering/tests/tests.cpp.
    @Test func theEngineGetsPointsAndColors() {
        let square: [SIMD2<Float>] = [[0, 0], [1, 0], [0, 1], [1, 1]], gradient = MeshGradient(width: 2, height: 2, points: square, colors: [black, white, black, white.opacity(0.5)])
        guard case .mesh(let mesh) = gradient.paint(in: EnvironmentValues()) else { Issue.record("no mesh"); return }
        let right = mesh.numbers { columns, rows, points, colors, background, smooth, perceptual in
            // The second corner: its place, then left, up, right and down
            #expect(points.count == 40 && zip(points[10..<20], [1, 0, 2.0 / 3, 0, 1, -1.0 / 3, 4.0 / 3, 0, 1, 1.0 / 3] as [Float]).allSatisfy { abs($0 - $1) < 0.001 })
            #expect(colors == [0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 1, 0.5, 0.5, 0.5, 0.5] && background == [0, 0, 0, 0])
            return columns == 2 && rows == 2 && smooth && !perceptual
        }
        #expect(right && mesh.fillsItsView)
    }
    @Test func aWrongNumberOfPointsShowsTheBackground() {
        let mesh = MeshGradient(width: 3, height: 3, points: [[0, 0]], colors: [white], background: black)
        #expect(mesh.paint(in: EnvironmentValues()) == .color(black.resolve(in: EnvironmentValues())))
    }
    @Test func perceptualBlendsKeepTheEnds() {
        let env = EnvironmentValues(), blue = Color.blue.resolve(in: env)
        let same = Color.blue.mix(with: .yellow, by: 0).resolve(in: env)
        #expect(abs(same.red - blue.red) < 0.01 && abs(same.green - blue.green) < 0.01 && abs(same.blue - blue.blue) < 0.01)
        #expect(white.mix(with: black, by: 0.5, in: .device).resolve(in: env).red == 0.5)
    }
}
