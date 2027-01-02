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
    /// A parameter of that name is nearer than the member.
    static func twice(read: @escaping () -> Int) -> Int { let read = { read() * 2 }; return read() }
}
/// The private names of an actor stay as private as each other.
actor Pages<Item: Sendable> {
    private typealias Page = [Item]
    private struct Pending { let task: Task<Page, any Error> }
    private var pending: [Int: Pending] = [:]
    func count(_ items: [Item]) async throws -> Int { pending[1] = Pending(task: Task { items }); return try await pending[1]!.task.value.count }
}
actor Names {
    private typealias Name = String
    private struct Kept { let name: Name }
    private let kept = Kept(name: "ab")
    func count() -> Int { kept.name.count }
}

@main struct Main {
    @MainActor static func main() async {
        var called = 0
        let row = Row(text: .constant("t"), count: 1, size: 2, flag: true, done: { called = $0 }) { Text("x") }
        row.done(row.count + row.size)
        let read = await Load.go()
        precondition(row.text == "t" && row.name == "a" && row.flag && row.tap == nil && called == 3, "row")
        precondition(Row<Text>.Inner(a: 2).a == 2 && Row<Text>.Inner().a == 1 && Hidden().sum == 2 && read == 3 && Load.twice(read: { 4 }) == 8, "others")
        let pages = try? await Pages<Int>().count([1, 2]), names = await Names().count()
        precondition(pages == 2 && names == 2, "actors")
        print("privates: ok")
    }
}
