// Says quickly whether a type conforms to a protocol.
//
// Swift's own answer, for `as? any P` and `is any P.Type`, is quick from the second time on. But the first time it looks through every
// conformance of every loaded library, for each pair of a type and a protocol. A large app has about 20,000 conformances and some new
// types on each page, so that took a third of its start and a tenth of a second for opening a page. Here all of them are read once.
import Foundation

@_silgen_name("swift_enumerateAllMetadataSections")
private func eachImage(_ body: @convention(c) (UnsafeRawPointer, UnsafeMutableRawPointer) -> Bool, _ context: UnsafeMutableRawPointer)
@_silgen_name("swift_getWitnessTable")
private func functions(_ conformance: UnsafeRawPointer, _ type: UnsafeRawPointer, _ conditions: UnsafeRawPointer?) -> UnsafeRawPointer
@_silgen_name("swift_getTypeContextDescriptor")
private func description(_ type: UnsafeRawPointer) -> UnsafeRawPointer?

final class Conformances: @unchecked Sendable {
    private struct Pair: Hashable { let type: UnsafeRawPointer, named: UnsafeRawPointer }
    private static let shared = Conformances()
    private let lock = NSLock()
    /// Where the compiler wrote down how a type conforms. Nil if that has conditions or is tied to an actor, so that only Swift can say.
    private var pairs: [Pair: UnsafeRawPointer?] = [:]
    private var images = 0

    private enum Answer { case no, ask, yes(UnsafeRawPointer) }
    /// What is known about a type itself, and a protocol given as `(any P).self`. Swift has to be asked about all that isn't a struct
    /// or an enum of Swift: the object in a variable may be of a subclass, for instance.
    private static func answer(_ type: Any.Type, _ existential: Any.Type) -> Answer {
        let metadata = unsafeBitCast(type, to: UnsafeRawPointer.self), asked = unsafeBitCast(existential, to: UnsafeRawPointer.self)
        let kind = metadata.load(as: Int.self)
        if kind == 0x302 || kind == 0x301 { return .no }  // a function or a tuple
        guard kind == 0x200 || kind == 0x201 || kind == 0x202, let described = metadata.load(fromByteOffset: 8, as: UnsafeRawPointer?.self) else { return .ask }
        // Types from C have a description in each library that uses them.
        guard described.load(as: UInt32.self) & 0x40 != 0 else { return .ask }
        guard isOneProtocol(asked) else { return .ask }
        guard let found = shared.find(Pair(type: described, named: asked.load(fromByteOffset: 16, as: UnsafeRawPointer.self))) else { return .no }
        return found.map { .yes(functions($0, metadata, nil)) } ?? .ask
    }
    /// The same for an object, or whatever a value of a protocol holds: its own type counts, and the classes above that.
    static func rulesOut(valueOf type: Any.Type, _ existential: Any.Type) -> Bool {
        guard var above = type as? AnyClass else { return rulesOut(type, existential) }
        let asked = unsafeBitCast(existential, to: UnsafeRawPointer.self)
        guard isOneProtocol(asked) else { return false }
        while true {
            // Classes of Objective-C have no description.
            guard let described = description(unsafeBitCast(above, to: UnsafeRawPointer.self)) else { return false }
            if shared.find(Pair(type: described, named: asked.load(fromByteOffset: 16, as: UnsafeRawPointer.self))) != nil { return false }
            guard let next = _getSuperclass(above) else { return true }
            above = next
        }
    }
    /// `any P` has its kind, flags, the number of protocols and then those. A superclass would come before them.
    private static func isOneProtocol(_ asked: UnsafeRawPointer) -> Bool {
        asked.load(as: Int.self) == 0x303 && asked.load(fromByteOffset: 12, as: UInt32.self) == 1 && asked.load(fromByteOffset: 8, as: UInt32.self) & 0x4000_0000 == 0
    }
    /// True if a value of this type certainly doesn't conform to the protocol, given as `(any P).self`. False if Swift has to be asked.
    static func rulesOut(_ type: Any.Type, _ existential: Any.Type) -> Bool {
        guard case .no = answer(type, existential) else { return false }
        // A cast looks into an optional.
        let metadata = unsafeBitCast(type, to: UnsafeRawPointer.self)
        return metadata.load(as: Int.self) != 0x202 || rulesOut(metadata.load(fromByteOffset: 16, as: Any.Type.self), existential)
    }
    /// The same as `type as? any P.Type`, which `cast` has to do. The protocol is given as `(any P).self`.
    static func type<Found>(_ type: Any.Type, as existential: Any.Type, _ cast: (Any.Type) -> Found?) -> Found? {
        assert(MemoryLayout<Found>.size == 16, "\(Found.self) isn't the type of a protocol")
        return switch answer(type, existential) {
        case .no: nil
        case .ask: cast(type)
        // `any P.Type` is a type and the functions with which it conforms.
        case .yes(let functions): unsafeBitCast((type, functions), to: Found.self)
        }
    }

    private func find(_ pair: Pair) -> UnsafeRawPointer?? {
        lock.lock(); defer { lock.unlock() }
        if let found = pairs[pair] { return found }
        // An image that was loaded since then can make a type conform that was there before.
        var count = 0
        eachImage({ _, count in count.assumingMemoryBound(to: Int.self).pointee += 1; return true }, &count)
        guard count != images else { return nil }
        images = count
        read()
        return pairs[pair]
    }

    private func read() {
        var sections: [UnsafeRawPointer] = []
        withUnsafeMutablePointer(to: &sections) {
            eachImage({ image, list in list.assumingMemoryBound(to: [UnsafeRawPointer].self).pointee.append(image); return true }, $0)
        }
        // After a version, the image's address and two unused words come the ranges: protocols, then conformances.
        let ranges = sections.compactMap { s in s.load(fromByteOffset: 48, as: UnsafeRawPointer?.self).map { UnsafeRawBufferPointer(start: $0, count: s.load(fromByteOffset: 56, as: Int.self)) } }
        pairs = Dictionary(minimumCapacity: ranges.reduce(0) { $0 + $1.count / 4 })
        func target(_ p: UnsafeRawPointer, _ distance: Int, isIndirect: Bool) -> UnsafeRawPointer? { isIndirect ? (p + distance).load(as: UnsafeRawPointer?.self) : p + distance }
        for range in ranges {
            for place in stride(from: 0, to: range.count, by: 4) {
                let record = range.baseAddress! + place, conformance = record + Int(record.load(as: Int32.self))
                let to = Int(conformance.load(as: Int32.self))
                guard let named = target(conformance, to & ~1, isIndirect: to & 1 != 0) else { continue }
                // 0 is a type of the same image, 1 one of another. The others are classes of Objective-C.
                let flags = conformance.load(fromByteOffset: 12, as: UInt32.self), kind = flags >> 3 & 7
                guard kind < 2, let type = target(conformance + 4, Int((conformance + 4).load(as: Int32.self)), isIndirect: kind == 1) else { continue }
                // The first one counts, as for Swift, unless one of them has conditions.
                let pair = Pair(type: type, named: named)
                if flags & 0x8ff00 != 0 { pairs[pair] = .some(nil) } else if pairs[pair] == nil { pairs[pair] = conformance }
            }
        }
    }
}
