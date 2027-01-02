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
}

enum FieldAccess {
    private final class Cache: @unchecked Sendable {
        let lock = NSLock()
        var fields: [ObjectIdentifier: [StoredField]] = [:]
    }
    private static let cache = Cache()

    /// Where a type has bindings, also inside the structs that it holds.
    private static func liveFields(of type: Any.Type) -> [StoredField] {
        fields(of: type).flatMap { field in
            field.type is any HoldsLiveValue.Type ? [field] : field.type is any DynamicProperty.Type || !isStruct(field.type) ? []
                : liveFields(of: field.type).map { StoredField(type: $0.type, offset: field.offset + $0.offset) }
        }
    }
    /// The view with the values that its bindings have now, if it has any.
    static func withPresentValues<V>(_ view: V) -> V? {
        let found = liveFields(of: V.self)
        if found.isEmpty { return nil }
        var copy = view
        withUnsafeMutablePointer(to: &copy) { start in
            for field in found {
                func replace<B: HoldsLiveValue>(_: B.Type) {
                    let place = (UnsafeMutableRawPointer(start) + field.offset).assumingMemoryBound(to: B.self)
                    place.pointee = place.pointee.withPresentValue()
                }
                _openExistential(field.type as! any HoldsLiveValue.Type, do: replace)
            }
        }
        return copy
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
                result.append(StoredField(type: fieldType, offset: runtimeFieldOffset(type, index: index)))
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
        if let comparable = left.pointee as? any ViewValueComparable {
            return comparable.isSameViewValue(as: right.pointee)
        }
        if let equatable = left.pointee as? any Equatable { return equatable.matches(right.pointee) }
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
