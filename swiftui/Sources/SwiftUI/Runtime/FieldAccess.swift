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
    /// The type as what it conforms to.
    let dynamic: (any DynamicProperty.Type)?, stored: (any StoredProperty.Type)?
    let isBox: Bool, isGesture: Bool
    init(type: Any.Type, offset: Int) {
        (self.type, self.offset) = (type, offset)
        dynamic = Conformances.type(type, as: (any DynamicProperty).self) { $0 as? any DynamicProperty.Type }
        stored = dynamic == nil ? nil : Conformances.type(type, as: (any StoredProperty).self) { $0 as? any StoredProperty.Type }
        let box: (any DynamicPropertyBox.Type)? = dynamic == nil ? nil : Conformances.type(type, as: (any DynamicPropertyBox).self) { $0 as? any DynamicPropertyBox.Type }
        let gesture: (any Gesture.Type)? = dynamic != nil ? nil : Conformances.type(type, as: (any Gesture).self) { $0 as? any Gesture.Type }
        (isBox, isGesture) = (box != nil, gesture != nil)
    }
}

enum FieldAccess {
    private final class Cache: @unchecked Sendable {
        let lock = NSLock()
        var fields: [ObjectIdentifier: [StoredField]] = [:]
        var comparing: [ObjectIdentifier: Comparing] = [:]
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

    struct Comparing {
        var asItself: (any ViewValueComparable.Type)?, asEquatable: (any Equatable.Type)?
        /// Where only a cast of the value can tell.
        var castsToItself: Bool, castsToEquatable: Bool
        /// The value has a type of its own, as an object or the value of a protocol.
        var hasOwnType: Bool
        /// A type of the system without parameters, whose `==` leaves nothing out.
        var isSystemValue = false
        /// Its own `==` would see what its bindings have now, in the old value as in the new one. Its node knows what they had.
        var readsLiveValues = false
        /// Whether a part of it can be an object of the app, which can say something else while it stays the same object.
        var holdsObjects = true
        /// Whether it can hold a closure that builds something.
        var holdsBuilders = false
    }
    private static let systemNames = ["Swift.", "SwiftUI.", "Foundation.", "FoundationEssentials."]
    /// A type that can hold itself, in an array for instance, adds nothing where it comes again, hence `seen`.
    private static func holdsObjects(_ type: Any.Type, _ seen: inout Set<ObjectIdentifier>) -> Bool {
        guard !isPlain(type), seen.insert(ObjectIdentifier(type)).inserted else { return false }
        if let known = cache.lock.withLock({ cache.comparing[ObjectIdentifier(type)] }) { return known.holdsObjects }
        let name = _typeName(type), kind = runtimeMetadataKind(type)
        if kind == 0x202 || kind == 0x301 || (kind == 0x200 || kind == 0x201) && name.hasPrefix("Swift.") { return Warming.parameters(of: type).contains { holdsObjects($0, &seen) } }
        if kind == 0x200 || kind == 0x201 {
            if isSystemValue(type, name) { return false }
            let fields = kind == 0x200 ? fields(of: type) : []
            return fields.isEmpty || fields.contains { holdsObjects($0.type, &seen) }
        }
        guard type is AnyClass else { return true }
        // What state says is followed by those that read it, and pictures, colors and fonts don't change.
        if name.hasPrefix("SwiftUI.") { return type is any ObservableObject.Type }
        return !["UIImage", "UIColor", "UIFont"].contains { name == $0 || name.hasSuffix("." + $0) } && !(type is AnyKeyPath.Type)
    }
    private static func isSystemValue(_ type: Any.Type, _ name: String) -> Bool {
        systemNames.contains(where: name.hasPrefix) && !name.contains("<") && Conformances.type(type, as: (any Equatable).self) { $0 as? any Equatable.Type } != nil
    }
    /// Whether it can hold a closure that builds something, outside of arrays and objects.
    private static func holdsBuilders(_ type: Any.Type) -> Bool {
        switch runtimeMetadataKind(type) {
        case 0x302: Closures.builds(type)
        case 0x303: true
        case 0x202, 0x201: !_typeName(type).hasPrefix("Swift.Dict") && Warming.parameters(of: type).contains { comparing($0).holdsBuilders }
        case 0x200, 0x301: fields(of: type).contains { comparing($0.type).holdsBuilders }
        default: false
        }
    }
    /// How values of a type are compared.
    static func comparing(_ type: Any.Type) -> Comparing {
        if let known = cache.lock.withLock({ cache.comparing[ObjectIdentifier(type)] }) { return known }
        let found = readComparing(type)
        cache.lock.withLock { cache.comparing[ObjectIdentifier(type)] = found }
        return found
    }
    static func readComparing(_ type: Any.Type) -> Comparing {
        let hasOwnType = ![0x200, 0x201, 0x202, 0x301, 0x302].contains(runtimeMetadataKind(type))
        let asItself = hasOwnType ? nil : Conformances.type(type, as: (any ViewValueComparable).self) { $0 as? any ViewValueComparable.Type }
        let asEquatable = hasOwnType || asItself != nil ? nil : Conformances.type(type, as: (any Equatable).self) { $0 as? any Equatable.Type }
        var found = Comparing(asItself: asItself, asEquatable: asEquatable,
                              castsToItself: !Conformances.rulesOut(valueOf: type, (any ViewValueComparable).self),
                              castsToEquatable: !Conformances.rulesOut(valueOf: type, (any Equatable).self), hasOwnType: hasOwnType)
        // As on iOS, the `==` of a view counts only if the view holds references or has `.equatable()`. Otherwise its parts are compared.
        if asEquatable != nil, isPlain(type), type is any View.Type, !(type is any ComparedView.Type) {
            found.asEquatable = nil
            found.castsToEquatable = false
        } else if asEquatable != nil {
            let name = _typeName(type)
            found.isSystemValue = systemNames.contains(where: name.hasPrefix) && !name.contains("<")
        }
        if asEquatable != nil, type is any View.Type { found.readsLiveValues = !liveFields(of: type).isEmpty }
        var seen: Set<ObjectIdentifier> = []
        found.holdsObjects = holdsObjects(type, &seen)
        found.holdsBuilders = holdsBuilders(type)
        return found
    }
    /// Whether values of the type hold no references.
    private static func isPlain(_ type: Any.Type) -> Bool {
        func isPlain<T>(_: T.Type) -> Bool { _isPOD(T.self) }
        return _openExistential(type, do: isPlain)
    }
    static func isStruct(_ type: Any.Type) -> Bool { runtimeMetadataKind(type) == 0x200 }

    /// The stored properties of a struct type or the parts of a tuple. Empty for every other kind of type.
    static func fields(of type: Any.Type) -> [StoredField] {
        if let known = cache.lock.withLock({ cache.fields[ObjectIdentifier(type)] }) { return known }
        let fields = readFields(of: type)
        cache.lock.withLock { cache.fields[ObjectIdentifier(type)] = fields }
        return fields
    }
    static func readFields(of type: Any.Type) -> [StoredField] {
        var result: [StoredField] = []
        if isStruct(type) || runtimeMetadataKind(type) == 0x301 {
            for index in 0..<runtimeFieldCount(type) {
                var metadata = FieldReflectionMetadata()
                let fieldType = runtimeFieldType(type, index: index, fieldMetadata: &metadata)
                metadata.freeFunction?(metadata.name)
                result.append(StoredField(type: fieldType, offset: runtimeFieldOffset(type, index: index)))
            }
        }
        return result
    }
}

/// What two values are compared for. A closure that only acts, such as a button's, reads its objects when it runs, so they have to be the same
/// ones and no more. One that builds something read them when it ran last, and they may say something else now.
enum Purpose { case view, action, builder }

/// Types that know how to compare themselves when deciding whether a view changed.
protocol ViewValueComparable {
    func isSameViewValue(as other: Any) -> Bool
    /// The same for a value that a closure holds: what the closure reads has to be the same too. See Runtime/Closures.swift.
    func isSameHeldValue(as other: Any, for purpose: Purpose) -> Bool
    /// A property that is filled in later and says yes before. In a closure its parts are compared.
    static var isFilledIn: Bool { get }
    /// See the function of this name. For enums, whose parts can't be looked at from outside.
    var readsObject: Bool { get }
}
extension ViewValueComparable {
    func isSameHeldValue(as other: Any, for purpose: Purpose) -> Bool { isSameViewValue(as: other) }
    static var isFilledIn: Bool { false }
    var readsObject: Bool { false }
}

/// Whether two values are interchangeable as view inputs. May report `false` for equal values
/// (the cost is one extra body call), but never `true` for different ones.
func valuesMatch<T>(_ a: T, _ b: T, for purpose: Purpose = .view) -> Bool {
    withUnsafePointer(to: a) { pa in
        withUnsafePointer(to: b) { pb in
            purpose == .view ? memoryMatches(T.self, UnsafeRawPointer(pa), UnsafeRawPointer(pb)) : heldMatches(T.self, UnsafeRawPointer(pa), UnsafeRawPointer(pb), for: purpose)
        }
    }
}

/// Looks at a view where it is. A view holds all the views in it, and `view as! V` copies everything, with a retain for each object in it.
/// At each level of a page that adds up. `view` has to be a `V`.
func look<V, R>(_ view: any View, as type: V.Type, _ work: (UnsafePointer<V>) -> R) -> R {
    assert(Swift.type(of: view) == V.self)
    return withUnsafePointer(to: view) { view in
        // Small values lie in the existential itself, others in a box behind the two words of each object.
        let held = UnsafeRawPointer(view), flags = unsafeBitCast(V.self as Any.Type, to: UnsafePointer<UnsafeRawPointer>.self)[-1].load(fromByteOffset: 80, as: UInt32.self)
        guard flags & 0x20000 != 0 else { return work(held.assumingMemoryBound(to: V.self)) }
        let mask = Int(flags & 0xFF)
        return work((held.load(as: UnsafeRawPointer.self) + (16 + mask) & ~mask).assumingMemoryBound(to: V.self))
    }
}
func look<V, R>(_ view: (any View)?, as type: V.Type, _ work: (UnsafePointer<V>) -> R) -> R { look(view!, as: type, work) }
/// The same as `valuesMatch` for two views of a type.
func viewsMatch<V>(_ a: any View, _ b: any View, as type: V.Type, for purpose: Purpose = .view) -> Bool {
    look(a, as: type) { a in look(b, as: type) { b in
        purpose == .view ? a == b || memoryMatches(type, UnsafeRawPointer(a), UnsafeRawPointer(b)) : heldMatches(type, UnsafeRawPointer(a), UnsafeRawPointer(b), for: purpose)
    } }
}

/// Whether there is a closure that builds something and holds one object of the app, and nothing else. Swift then keeps that object as the
/// closure's own, so a closure that was made again looks like the one before. It has to run again, since the object can say something else.
private func readsObject(_ type: Any.Type, _ a: UnsafeRawPointer) -> Bool {
    guard FieldAccess.comparing(type).holdsBuilders else { return false }
    func look<T>(_: T.Type) -> Bool {
        let kind = unsafeBitCast(T.self as Any.Type, to: UnsafePointer<Int>.self)[0]
        if kind == 0x302 { return Closures.holdsOneObject(a) }
        if let type = FieldAccess.comparing(T.self).asItself {
            func look<C: ViewValueComparable>(_: C.Type) -> Bool { a.assumingMemoryBound(to: C.self).pointee.readsObject }
            return look(type)
        }
        if kind == 0x303 { return openedReadsObject(a.assumingMemoryBound(to: T.self).pointee) }
        return FieldAccess.fields(of: T.self).contains { readsObject($0.type, a + $0.offset) }
    }
    return _openExistential(type, do: look)
}
func valueReadsObject<T>(_ value: T) -> Bool { withUnsafePointer(to: value) { readsObject(T.self, UnsafeRawPointer($0)) } }
/// The value of a protocol. A large one lies in a box, and if that is the same, it wasn't made again.
private func openedReadsObject(_ value: Any) -> Bool {
    func open<V>(_ type: V.Type) -> Bool {
        let flags = unsafeBitCast(V.self as Any.Type, to: UnsafePointer<UnsafeRawPointer>.self)[-1].load(fromByteOffset: 80, as: UInt32.self)
        return flags & 0x20000 == 0 && (value as? V).map { valueReadsObject($0) } == true
    }
    let own = Swift.type(of: value)
    return !(own is AnyClass) && FieldAccess.comparing(own).holdsBuilders && _openExistential(own, do: open)
}

private func memoryMatches(_ type: Any.Type, _ a: UnsafeRawPointer, _ b: UnsafeRawPointer) -> Bool {
    func compare<T>(_: T.Type) -> Bool {
        if MemoryLayout<T>.size == 0 { return true }
        if memcmp(a, b, MemoryLayout<T>.size) == 0 { return !readsObject(type, a) }
        let left = a.assumingMemoryBound(to: T.self), right = b.assumingMemoryBound(to: T.self)
        var knows = FieldAccess.comparing(T.self)
        if knows.hasOwnType { knows = FieldAccess.comparing(Swift.type(of: left.pointee as Any)); (knows.asItself, knows.asEquatable) = (nil, nil) }
        if let type = knows.asItself {
            func compare<C: ViewValueComparable>(_: C.Type) -> Bool { a.assumingMemoryBound(to: C.self).pointee.isSameViewValue(as: right.pointee) }
            return compare(type)
        }
        if knows.castsToItself, let comparable = left.pointee as? any ViewValueComparable {
            return comparable.isSameViewValue(as: right.pointee)
        }
        if knows.readsLiveValues { return false }
        if let type = knows.asEquatable {
            func compare<E: Equatable>(_: E.Type) -> Bool { a.assumingMemoryBound(to: E.self).pointee == b.assumingMemoryBound(to: E.self).pointee }
            return compare(type)
        }
        if knows.castsToEquatable, let equatable = left.pointee as? any Equatable { return equatable.matches(right.pointee) }
        let fields = FieldAccess.fields(of: T.self)
        guard !fields.isEmpty else { return Closures.match(T.self, a, b) }
        return fields.allSatisfy { memoryMatches($0.type, a + $0.offset, b + $0.offset) }
    }
    return _openExistential(type, do: compare)
}

/// What the view's own `==` says.
func equatableMatch<V>(_ a: V, _ b: V) -> Bool { (a as! any Equatable).matches(b) }

/// A view that is always compared with its `==`.
protocol ComparedView {}
extension EquatableView: ComparedView {}

extension Equatable {
    fileprivate func matches(_ other: Any) -> Bool { (other as? Self) == self }
}

/// Enums have no fields to compare one by one, and the unused bytes of a copy can differ.
extension Optional: ViewValueComparable {
    var readsObject: Bool { map { valueReadsObject($0) } ?? false }
    func isSameViewValue(as other: Any) -> Bool { matches(other, for: .view) }
    func isSameHeldValue(as other: Any, for purpose: Purpose) -> Bool { matches(other, for: purpose) }
    private func matches(_ other: Any, for purpose: Purpose) -> Bool {
        switch (self, other as? Self) {
        case (.none, .some(.none)): true
        case (.some(let a), .some(.some(let b))): valuesMatch(a, b, for: purpose)
        default: false
        }
    }
}
extension _ConditionalContent: ViewValueComparable {
    var readsObject: Bool { switch storage { case .first(let a): valueReadsObject(a); case .second(let b): valueReadsObject(b) } }
    func isSameViewValue(as other: Any) -> Bool { matches(other, for: .view) }
    func isSameHeldValue(as other: Any, for purpose: Purpose) -> Bool { matches(other, for: purpose) }
    private func matches(_ other: Any, for purpose: Purpose) -> Bool {
        switch (storage, (other as? Self)?.storage) {
        case (.first(let a), .first(let b)): valuesMatch(a, b, for: purpose)
        case (.second(let a), .second(let b)): valuesMatch(a, b, for: purpose)
        default: false
        }
    }
}
/// Its list of views repeats the value.
extension TupleView: ViewValueComparable {
    var readsObject: Bool { valueReadsObject(value) }
    func isSameViewValue(as other: Any) -> Bool { (other as? Self).map { valuesMatch(value, $0.value) } ?? false }
    func isSameHeldValue(as other: Any, for purpose: Purpose) -> Bool { (other as? Self).map { valuesMatch(value, $0.value, for: purpose) } ?? false }
}
extension AnyView: ViewValueComparable {
    var readsObject: Bool { openedReadsObject(view) }
    func isSameViewValue(as other: Any) -> Bool { matches(other, for: .view) }
    func isSameHeldValue(as other: Any, for purpose: Purpose) -> Bool { matches(other, for: purpose) }
    private func matches(_ other: Any, for purpose: Purpose) -> Bool {
        guard let other = (other as? Self)?.view, type(of: other) == type(of: view) else { return false }
        func compare<V: View>(_ mine: V) -> Bool { viewsMatch(mine, other, as: V.self, for: purpose) }
        return compare(view)
    }
}
