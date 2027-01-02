// Access to a struct's stored properties by offset, through the entry points that the open
// source Swift runtime exports for Mirror.
import Foundation

@_silgen_name("swift_getMetadataKind")
private func runtimeMetadataKind(_ type: Any.Type) -> UInt
@_silgen_name("swift_reflectionMirror_recursiveCount")
private func runtimeFieldCount(_ type: Any.Type) -> Int
@_silgen_name("swift_reflectionMirror_recursiveChildOffset")
private func runtimeFieldOffset(_ type: Any.Type, index: Int) -> Int

private typealias NameFree = @convention(c) (UnsafePointer<CChar>?) -> Void
private struct FieldReflectionMetadata {
    var name: UnsafePointer<CChar>? = nil
    var freeFunction: NameFree? = nil
    var isStrong = false
    var isVar = false
}
@_silgen_name("swift_reflectionMirror_recursiveChildMetadata")
private func runtimeFieldType(_ type: Any.Type, index: Int, fieldMetadata: UnsafeMutablePointer<FieldReflectionMetadata>) -> Any.Type

struct StoredField {
    let type: Any.Type
    let offset: Int
    /// False if it certainly isn't one.
    let mayBeDynamic: Bool, mayBeGesture: Bool
}

enum FieldAccess {
    private final class Cache: @unchecked Sendable {
        let lock = NSLock()
        var fields: [ObjectIdentifier: [StoredField]] = [:]
        var comparing: [ObjectIdentifier: Comparing] = [:], functions: [UnsafeRawPointer: UnsafeRawPointer] = [:]
    }
    private static let cache = Cache()

    struct Comparing {
        var asItself: (any ViewValueComparable.Type)?
        var bySelf: Bool, byEquatable: Bool
    }
    /// Whether a value may know itself how to compare. Nearly all views don't. `asItself` is the type if that is certain.
    static func comparing(_ type: Any.Type) -> Comparing {
        cache.lock.lock()
        defer { cache.lock.unlock() }
        if let known = cache.comparing[ObjectIdentifier(type)] { return known }
        var found = Comparing(asItself: nil, bySelf: !Conformances.rulesOut(type, (any ViewValueComparable).self), byEquatable: !Conformances.rulesOut(type, (any Equatable).self))
        if found.bySelf, (0x200...0x202).contains(runtimeMetadataKind(type)) { found.asItself = comparable(type); found.bySelf = false }
        cache.comparing[ObjectIdentifier(type)] = found
        return found
    }
    /// The type as one that compares itself. Swift takes long to find that out for each new kind of `Optional` or `_ConditionalContent`. All
    /// kinds of a generic type share their functions for this protocol, which has no conditions, so Swift is only asked for the first.
    private static func comparable(_ type: Any.Type) -> (any ViewValueComparable.Type)? {
        let described = unsafeBitCast(type, to: UnsafePointer<UnsafeRawPointer>.self)[1]
        if let functions = cache.functions[described] { return unsafeBitCast((type, functions), to: (any ViewValueComparable.Type).self) }
        guard let asked = type as? any ViewValueComparable.Type else { return nil }
        cache.functions[described] = unsafeBitCast(asked, to: (UnsafeRawPointer, UnsafeRawPointer).self).1
        return asked
    }
    static func isStruct(_ type: Any.Type) -> Bool { runtimeMetadataKind(type) == 0x200 }

    /// The stored properties of a struct type or the parts of a tuple. Empty for every other kind of type.
    static func fields(of type: Any.Type) -> [StoredField] {
        cache.lock.lock()
        defer { cache.lock.unlock() }
        if let known = cache.fields[ObjectIdentifier(type)] { return known }
        var result: [StoredField] = []
        if isStruct(type) || runtimeMetadataKind(type) == 0x301 {
            for index in 0..<runtimeFieldCount(type) {
                var metadata = FieldReflectionMetadata()
                let fieldType = runtimeFieldType(type, index: index, fieldMetadata: &metadata)
                metadata.freeFunction?(metadata.name)
                result.append(StoredField(type: fieldType, offset: runtimeFieldOffset(type, index: index),
                                          mayBeDynamic: !Conformances.rulesOut(fieldType, (any DynamicProperty).self),
                                          mayBeGesture: !Conformances.rulesOut(fieldType, (any Gesture).self)))
            }
        }
        cache.fields[ObjectIdentifier(type)] = result
        return result
    }
}

/// Types that know how to compare themselves when deciding whether a view changed.
protocol ViewValueComparable {
    func isSameViewValue(as other: Any) -> Bool
}

/// Whether two values are interchangeable as view inputs. May report `false` for equal values
/// (the cost is one extra body call), but never `true` for different ones.
func valuesMatch<T>(_ a: T, _ b: T) -> Bool {
    withUnsafePointer(to: a) { pa in
        withUnsafePointer(to: b) { pb in
            memoryMatches(T.self, UnsafeRawPointer(pa), UnsafeRawPointer(pb))
        }
    }
}

private func memoryMatches(_ type: Any.Type, _ a: UnsafeRawPointer, _ b: UnsafeRawPointer) -> Bool {
    func compare<T>(_: T.Type) -> Bool {
        if MemoryLayout<T>.size == 0 || memcmp(a, b, MemoryLayout<T>.size) == 0 { return true }
        let left = a.assumingMemoryBound(to: T.self), right = b.assumingMemoryBound(to: T.self)
        let knows = FieldAccess.comparing(T.self)
        if let type = knows.asItself {
            func compare<C: ViewValueComparable>(_: C.Type) -> Bool { a.assumingMemoryBound(to: C.self).pointee.isSameViewValue(as: right.pointee) }
            return compare(type)
        }
        if knows.bySelf, let comparable = left.pointee as? any ViewValueComparable {
            return comparable.isSameViewValue(as: right.pointee)
        }
        if knows.byEquatable, let equatable = left.pointee as? any Equatable { return equatable.matches(right.pointee) }
        let fields = FieldAccess.fields(of: T.self)
        guard !fields.isEmpty else { return false }
        return fields.allSatisfy { memoryMatches($0.type, a + $0.offset, b + $0.offset) }
    }
    return _openExistential(type, do: compare)
}

extension Equatable {
    fileprivate func matches(_ other: Any) -> Bool { (other as? Self) == self }
}

/// Enums have no fields to compare one by one, and the unused bytes of a copy can differ.
extension Optional: ViewValueComparable {
    func isSameViewValue(as other: Any) -> Bool {
        switch (self, other as? Self) {
        case (.none, .some(.none)): true
        case (.some(let a), .some(.some(let b))): valuesMatch(a, b)
        default: false
        }
    }
}
extension _ConditionalContent: ViewValueComparable {
    func isSameViewValue(as other: Any) -> Bool {
        switch (storage, (other as? Self)?.storage) {
        case (.first(let a), .first(let b)): valuesMatch(a, b)
        case (.second(let a), .second(let b)): valuesMatch(a, b)
        default: false
        }
    }
}
