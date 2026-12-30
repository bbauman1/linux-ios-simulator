import Combine
import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

extension UserDefaults { fileprivate var level: Int { integer(forKey: "level") } }

@MainActor @Suite struct InlineImageTests {
    @Test func imagesTakeRoomInsideText() {
        func width(_ text: Text) -> CGFloat {
            var width: CGFloat = 0
            let host = ViewHost(rootView: text.fixedSize().onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }, size: CGSize(width: 390, height: 844))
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
        let host = ViewHost(rootView: Level(level: AppStorage(wrappedValue: 1, "level", store: store)) { seen.append($0) }, size: CGSize(width: 390, height: 844))
        host.update()
        store.set(7, forKey: "level"); host.update()
        store.set("x", forKey: "other"); host.update()
        #expect(seen == [1, 7])
    }
}
#endif
