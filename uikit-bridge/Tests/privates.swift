import SwiftUI
import UIKit

// Structs with private properties that have a value: the initializer that Swift writes leaves them out (SE-0502)
@MainActor final class Zones { static let shared = Zones() }
struct Row<Content: View>: View {
    @Binding var text: String
    let count, size: Int
    var name = "a", flag = false
    var done: (Int) -> Void
    var tap: (@MainActor () -> Void)?
    @State private var open = false
    private var zones = Zones.shared
    @ViewBuilder var content: Content
    var body: some View { content }
    struct Inner { var a = 1; fileprivate var b: Int? }
}
/// Only private ones: Swift's own `init()` is enough, and a second would clash.
struct Hidden { private var a = 1; private var b: Int?; var sum: Int { a + (b ?? 1) } }
struct Load {
    static func go() async -> Int { let read = await Task.detached { read() }.value; return read }
    nonisolated private static func read() -> Int { 3 }
}

@main struct Main {
    @MainActor static func main() async {
        var called = 0
        let row = Row(text: .constant("t"), count: 1, size: 2, flag: true, done: { called = $0 }) { Text("x") }
        row.done(row.count + row.size)
        let read = await Load.go()
        precondition(row.text == "t" && row.name == "a" && row.flag && row.tap == nil && called == 3, "row")
        precondition(Row<Text>.Inner(a: 2).a == 2 && Row<Text>.Inner().a == 1 && Hidden().sum == 2 && read == 3, "others")
        print("privates: ok")
    }
}
