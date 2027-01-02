// Gets the types of a page ready before they are shown.
//
// Swift builds the description of a generic type the first time it is used, and looks up what it conforms to. The body of a page is one type
// with hundreds of others in it, also those of the branches that aren't shown yet, so the first time a branch appears used to take a tenth
// of a second in a large app. But the types are known as soon as the page is, and Swift can build them on any thread. So that happens
// beside the app. It runs no code of the app, and keeps nothing: Swift itself remembers.
import Foundation

enum Warming {
    private static let queue = DispatchQueue(label: "tapsim.types", qos: .utility)
    nonisolated(unsafe) private static var seen: Set<ObjectIdentifier> = []  // only on the queue
    /// Whether the compiler's description of a type says that it is generic, and where its parameters are then.
    private static func parameters(of type: Any.Type) -> [Any.Type] {
        let metadata = unsafeBitCast(type, to: UnsafeRawPointer.self), kind = metadata.load(as: Int.self)
        if kind == 0x202 { return [metadata.load(fromByteOffset: 16, as: Any.Type.self)] }
        if kind == 0x301 { return (0..<metadata.load(fromByteOffset: 8, as: Int.self)).map { metadata.load(fromByteOffset: 24 + 16 * $0, as: Any.Type.self) } }
        guard kind == 0x200 || kind == 0x201, let description = metadata.load(fromByteOffset: 8, as: UnsafeRawPointer?.self), description.load(as: UInt32.self) & 0x80 != 0 else { return [] }
        // After the 28 bytes of a struct or an enum and two places for the runtime: how many parameters, conditions, and arguments there are.
        let count = Int(description.load(fromByteOffset: 36, as: UInt16.self)), arguments = Int(description.load(fromByteOffset: 40, as: UInt16.self)), flags = description.load(fromByteOffset: 42, as: UInt16.self)
        // One byte each after that says what a parameter is. 0x80 is a type with an argument of its own. Packs and numbers are not worth reading here.
        guard flags & 1 == 0, arguments >= count, (0..<count).allSatisfy({ description.load(fromByteOffset: 44 + $0, as: UInt8.self) == 0x80 }) else { return [] }
        return (0..<count).map { metadata.load(fromByteOffset: 16 + 8 * $0, as: Any.Type.self) }
    }

    /// For each new type of the app's views.
    static func prepare(_ type: any View.Type) { queue.async { warm(type) } }
    /// How many bodies inside bodies are followed. A generic view can hold itself with a larger type each time, without an end.
    static let deepest = 12
    /// Goes through a type and all in it, and says how many there were. With a list, since a page is deeper than a thread's stack allows.
    @discardableResult static func warm(_ type: Any.Type) -> Int {
        var waiting: [(type: Any.Type, depth: Int)] = [(type, 0)], count = 0
        while let (type, depth) = waiting.popLast() {
            guard seen.insert(ObjectIdentifier(type)).inserted else { continue }
            count += 1
            // Asks for what the body does as a view, and not for its type alone.
            @inline(never) func body<V: View>(_: V.Type) { waiting.append((V.self, depth + 1)) }
            func view<V: View>(_: V.Type) {
                guard V.Body.self != Never.self, depth < deepest else { return }
                _ = CompositeNode<V>.self as AnyClass
                body(V.Body.self)
            }
            func modifier<M: ViewModifier>(_: M.Type) {
                if depth < deepest { waiting.append((ModifierBody<M>.self, depth)) }
            }
            if let type = type as? any View.Type { view(type) } else if let type = type as? any ViewModifier.Type { modifier(type) }
            _ = FieldAccess.readFields(of: type)
            _ = FieldAccess.readComparing(type)
            _ = type as? any PrimitiveView.Type
            waiting += parameters(of: type).map { ($0, depth) }
        }
        return count
    }
    /// For tests: waits until the types of a view are ready, and says how many were new.
    static func prepareNow(_ type: any View.Type) -> Int { queue.sync { warm(type) } }
}
