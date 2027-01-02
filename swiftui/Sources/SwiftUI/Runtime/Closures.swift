// Whether two closures do the same: they run the same code and hold the same values.
//
// Most modifiers keep a closure, and so do buttons and everything with a builder. Each time a body runs it makes new ones, so without this
// a view with a modifier would never be the same as before, and all that is in it would be worked out again. Apple's SwiftUI compares
// closures this way too. A closure whose only content is a variable looks like one that holds the value, so then the value counts. The compiler describes what each closure holds for debuggers and Mirror, and the runtime reads those types.
import Foundation

@_silgen_name("swift_getTypeByMangledNameInContext")
private func runtimeType(_ name: UnsafeRawPointer, _ length: Int, _ context: UnsafeRawPointer?, _ arguments: UnsafeRawPointer?) -> Any.Type?

@_silgen_name("swift_getTypeContextDescriptor")
private func typeDescription(_ type: UnsafeRawPointer) -> UnsafeRawPointer?

enum Closures {
    private enum Kind { case value(Any.Type), function(acts: Bool), reference, types }
    private struct Held { let kind: Kind, offset: Int, size: Int }
    /// The metadata of what a closure holds, and the types that its generic function was called with.
    private struct Key: Hashable { let metadata: UnsafeRawPointer; var types: (UInt, UInt, UInt, UInt) = (0, 0, 0, 0)
        static func == (a: Key, b: Key) -> Bool { a.metadata == b.metadata && a.types == b.types }
        func hash(into hasher: inout Hasher) { hasher.combine(metadata); hasher.combine(types.0); hasher.combine(types.1) }
    }
    private final class Cache: @unchecked Sendable {
        let lock = NSLock()
        /// By the metadata of what a closure holds. Nil if something in it can't be compared, such as a variable that changes.
        var held: [Key: [Held]?] = [:]
    }
    private static let cache = Cache()

    /// False for anything that isn't a closure. `purpose` is that of the closure which holds these, if one does.
    static func match(_ type: Any.Type, _ a: UnsafeRawPointer, _ b: UnsafeRawPointer, in purpose: Purpose = .view) -> Bool {
        // A function of Swift, not of C or a block: its code, and the object with what it holds.
        let metadata = unsafeBitCast(type, to: UnsafePointer<Int>.self)
        guard metadata[0] == 0x302, metadata[1] & 0xFF0000 == 0 else { return false }
        // Kept by both, not made again. In a builder that was made again it is called again.
        if purpose != .builder, memcmp(a, b, 16) == 0 { return !builds(type) || !holdsOneObject(a) }
        return match(a, b, for: builds(type) ? .builder : .action)
    }
    /// Whether a closure builds something, or else only acts: that has no result, and no `inout` or the like. A canvas draws what it reads.
    static func builds(_ type: Any.Type) -> Bool {
        let metadata = unsafeBitCast(type, to: UnsafePointer<Int>.self)
        return metadata[1] & 0xFF0000 == 0 && (metadata[2] != unsafeBitCast(Void.self as Any.Type, to: Int.self) || metadata[1] & 0x200_0000 != 0)
    }
    /// Whether what a closure holds is one object of the app itself. Otherwise it is made for the closure, with a metadata of kind 0x400.
    static func holdsOneObject(_ a: UnsafeRawPointer) -> Bool {
        guard let held = a.load(fromByteOffset: 8, as: UnsafeRawPointer?.self) else { return false }
        let metadata = held.load(as: UnsafeRawPointer.self), kind = metadata.load(as: Int.self)
        return (kind == 0 || kind > 0x7FF) && FieldAccess.comparing(unsafeBitCast(metadata, to: Any.Type.self)).holdsObjects
    }
    private static func match(_ a: UnsafeRawPointer, _ b: UnsafeRawPointer, for purpose: Purpose) -> Bool {
        guard a.load(as: UInt.self) == b.load(as: UInt.self) else { return false }
        let (left, right) = (a.load(fromByteOffset: 8, as: UnsafeRawPointer?.self), b.load(fromByteOffset: 8, as: UnsafeRawPointer?.self))
        if left == right, purpose == .action || left == nil { return true }
        guard let left, let right, left.load(as: UnsafeRawPointer.self) == right.load(as: UnsafeRawPointer.self),
              let held = held(left) else { return false }
        return held.allSatisfy {
            let left = left + $0.offset, right = right + $0.offset
            switch $0.kind {
            case .value(let type): return heldMatches(type, left, right, for: purpose)
            case .function(let acts): return match(left, right, for: acts ? .action : purpose)
            case .types: return memcmp(left, right, $0.size) == 0
            case .reference: return purpose == .action && memcmp(left, right, $0.size) == 0
            }
        }
    }
    private static func held(_ object: UnsafeRawPointer) -> [Held]? {
        let metadata = object.load(as: UnsafeRawPointer.self)
        // A closure that holds one object only may have that object here.
        guard metadata.load(as: Int.self) == 0x400, let description = metadata.load(fromByteOffset: 16, as: UnsafeRawPointer?.self) else { return nil }
        let generic = Int(description.load(fromByteOffset: 8, as: UInt32.self)), types = object + start(metadata)
        guard generic <= 4 else { return nil }
        func type(_ index: Int) -> UInt { index < generic ? types.load(fromByteOffset: 8 * index, as: UInt.self) : 0 }
        let key = Key(metadata: metadata, types: (type(0), type(1), type(2), type(3)))
        cache.lock.lock()
        defer { cache.lock.unlock() }
        if let known = cache.held[key] { return known }
        let found = read(metadata, description, generic, types)
        cache.held[key] = .some(found)
        return found
    }
    /// Where the values begin. Zero if the compiler couldn't say, as with types whose size only the runtime knows. Then it's after the object's header.
    private static func start(_ metadata: UnsafeRawPointer) -> Int { max(16, Int(metadata.load(fromByteOffset: 8, as: UInt32.self))) }
    private static func read(_ metadata: UnsafeRawPointer, _ description: UnsafeRawPointer, _ generic: Int, _ types: UnsafeRawPointer) -> [Held]? {
        let count = Int(description.load(as: UInt32.self)), isGeneric = description.load(fromByteOffset: 4, as: UInt32.self) > 0
        let parameters = isGeneric ? Parameters(description, types) : nil
        // The runtime stops the app if it has to find a type in a parameter that it doesn't know.
        if isGeneric, parameters == nil { return nil }
        var offset = start(metadata), held: [Held] = []
        // The types that a generic function was called with come first.
        if generic > 0 { held.append(Held(kind: .types, offset: offset, size: 8 * generic)) }
        offset += 8 * generic
        for index in 0..<count {
            let place = description + 12 + 4 * index, distance = Int(place.load(as: Int32.self))
            guard distance != 0 else { return nil }
            let name = place + distance, length = length(name)
            if let acts = function(name, length) {
                offset = (offset + 7) & ~7
                held.append(Held(kind: .function(acts: acts), offset: offset, size: 16))
                offset += 16
                continue
            }
            guard let type = parameters.map({ $0.type(name, length) }) ?? runtimeType(name, length, nil, nil) else { return nil }
            func layout<T>(_: T.Type) -> (Int, Int) { (MemoryLayout<T>.size, MemoryLayout<T>.alignment) }
            let (size, alignment) = _openExistential(type, do: layout)
            offset = (offset + alignment - 1) & ~(alignment - 1)
            // Weak and unowned references aren't what their type says.
            let ending = length > 2 && name.load(fromByteOffset: length - 2, as: UInt8.self) == UInt8(ascii: "X") ? name.load(fromByteOffset: length - 1, as: UInt8.self) : 0
            held.append(Held(kind: [UInt8(ascii: "w"), UInt8(ascii: "o"), UInt8(ascii: "u")].contains(ending) ? .reference : .value(type), offset: offset, size: size))
            offset += size
        }
        return held
    }
    /// The types that stand for the parameters of a generic function.
    private struct Parameters {
        /// Those of a function, or of a type or protocol it is in, and then the function's own.
        private var outer: [UnsafeRawPointer?] = [nil, nil, nil], inner: [UnsafeRawPointer?] = [nil, nil]
        init?(_ description: UnsafeRawPointer, _ types: UnsafeRawPointer) {
            func text(_ place: UnsafeRawPointer) -> String {
                let name = place + Int(place.load(as: Int32.self))
                return String(decoding: UnsafeRawBufferPointer(start: name, count: Closures.length(name)), as: UTF8.self)
            }
            let sources = description + 12 + 4 * Int(description.load(as: UInt32.self))
            for index in 0..<Int(description.load(fromByteOffset: 4, as: UInt32.self)) {
                let place = text(sources + 8 * index + 4)
                // "B0" is the first of the types at the front. Others would have to be taken out of a value.
                guard place.hasPrefix("B"), let number = Int(place.dropFirst()), number < 4 else { return nil }
                let type = types.load(fromByteOffset: 8 * number, as: UnsafeRawPointer.self)
                switch text(sources + 8 * index) {
                case "x": outer[0] = type
                case "q_": outer[1] = type
                case "q0_": outer[2] = type
                case "qd__": inner[0] = type
                case "qd_0_": inner[1] = type
                default: return nil
                }
            }
        }
        private enum One<A> { enum One<B> {}; enum Two<B, C> {} }
        private enum Two<A, B> { enum One<C> {}; enum Two<C, D> {} }
        private enum Three<A, B, C> {}
        func type(_ name: UnsafeRawPointer, _ length: Int) -> Any.Type? {
            // The runtime puts types in for parameters as in a generic type with as many of them. Here those have no other use.
            let shape: Any.Type, given: [UnsafeRawPointer?]
            switch (outer.filter { $0 != nil }.count, inner.filter { $0 != nil }.count) {
            case (1, 0): (shape, given) = (One<Int>.self, [outer[0]])
            case (2, 0): (shape, given) = (Two<Int, Int>.self, [outer[0], outer[1]])
            case (3, 0): (shape, given) = (Three<Int, Int, Int>.self, outer)
            case (1, 1): (shape, given) = (One<Int>.One<Int>.self, [outer[0], inner[0]])
            case (1, 2): (shape, given) = (One<Int>.Two<Int, Int>.self, [outer[0], inner[0], inner[1]])
            case (2, 1): (shape, given) = (Two<Int, Int>.One<Int>.self, [outer[0], outer[1], inner[0]])
            case (2, 2): (shape, given) = (Two<Int, Int>.Two<Int, Int>.self, [outer[0], outer[1], inner[0], inner[1]])
            default: return nil
            }
            let types = given.compactMap { $0 }
            guard types.count == given.count, let shape = typeDescription(unsafeBitCast(shape, to: UnsafeRawPointer.self)) else { return nil }
            return types.withUnsafeBytes { runtimeType(name, length, shape, $0.baseAddress) }
        }
    }
    /// A closure in a closure is named by how it is called, and ends with "Ieg", a small letter for each argument and "_". The runtime doesn't
    /// read those names. Capital letters stand for other kinds, such as functions of C. Nil if it isn't one, and otherwise whether it only acts.
    private static func function(_ name: UnsafeRawPointer, _ length: Int) -> Bool? {
        func letter(_ index: Int) -> UInt8 { index < 0 ? 0 : name.load(fromByteOffset: index, as: UInt8.self) }
        var index = length - 1
        guard letter(index) == UInt8(ascii: "_") else { return nil }
        repeat { index -= 1 } while (UInt8(ascii: "a")...UInt8(ascii: "z")).contains(letter(index)) || letter(index) == UInt8(ascii: "H")
        guard letter(index) == UInt8(ascii: "I"), letter(index + 1) == UInt8(ascii: "e"), letter(index + 2) == UInt8(ascii: "g") else { return nil }
        // These take nothing that they could change, and return nothing. All others count as builders.
        return (index + 3..<length - 1).allSatisfy { [UInt8(ascii: "n"), UInt8(ascii: "g"), UInt8(ascii: "y")].contains(letter($0)) }
    }
    /// Names end with a zero, but hold references of four or eight bytes that may have some.
    private static func length(_ name: UnsafeRawPointer) -> Int {
        var end = 0
        while case let byte = name.load(fromByteOffset: end, as: UInt8.self), byte != 0 {
            end += byte <= 0x17 ? 5 : byte <= 0x1F ? 9 : 1
        }
        return end
    }
}

/// Like `memoryMatches`, but strict, as what a closure does with its values isn't known. Objects have to be the same ones, and an app's own
/// `==` doesn't count, since it may leave something out. For a closure that builds something, no object of the app will do.
func heldMatches(_ type: Any.Type, _ a: UnsafeRawPointer, _ b: UnsafeRawPointer, for purpose: Purpose) -> Bool {
    func compare<T>(_: T.Type) -> Bool {
        let knows = FieldAccess.comparing(T.self)
        if MemoryLayout<T>.size == 0 || memcmp(a, b, MemoryLayout<T>.size) == 0 && (purpose == .action || !knows.holdsObjects) { return true }
        if let type = knows.asItself, !type.isFilledIn {
            func compare<C: ViewValueComparable>(_: C.Type) -> Bool {
                a.assumingMemoryBound(to: C.self).pointee.isSameHeldValue(as: b.assumingMemoryBound(to: C.self).pointee, for: purpose)
            }
            return compare(type)
        }
        if knows.hasOwnType {
            // An object, a number or the value of a protocol. Only what that holds can be looked at.
            guard unsafeBitCast(T.self as Any.Type, to: UnsafePointer<Int>.self)[0] == 0x303 else { return false }
            let (left, right) = (a.assumingMemoryBound(to: T.self).pointee as Any, b.assumingMemoryBound(to: T.self).pointee as Any)
            let own = Swift.type(of: left)
            guard own == Swift.type(of: right) else { return false }
            if own is AnyClass { return !FieldAccess.comparing(own).holdsObjects && left as AnyObject === right as AnyObject }
            func open<V>(_: V.Type) -> Bool {
                guard let left = left as? V, let right = right as? V else { return false }
                return valuesMatch(left, right, for: purpose)
            }
            return _openExistential(own, do: open)
        }
        if knows.isSystemValue, let type = knows.asEquatable {
            func compare<E: Equatable>(_: E.Type) -> Bool { a.assumingMemoryBound(to: E.self).pointee == b.assumingMemoryBound(to: E.self).pointee }
            return compare(type)
        }
        let fields = FieldAccess.fields(of: T.self)
        guard !fields.isEmpty else { return Closures.match(T.self, a, b, in: purpose) }
        return fields.allSatisfy { heldMatches($0.type, a + $0.offset, b + $0.offset, for: purpose) }
    }
    return _openExistential(type, do: compare)
}
