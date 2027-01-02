// The part of the Objective-C runtime's interface that apps use from Swift. On iOS, Foundation and UIKit bring it along.
// Classes made in Swift have no Objective-C methods here, so looking one up finds nothing, except for those of UIKit, and code that swaps methods leaves them alone.
import Foundation
import Synchronization

public typealias Method = OpaquePointer
/// The implementation of a method. It can only be called through a closure type of one of the shapes in UIKit's `unsafeBitCast`.
public struct IMP: Equatable { public static func == (a: Self, b: Self) -> Bool { a.object === b.object && a.name == b.name }; public let object: AnyObject, name: String; public init(object: AnyObject, name: String) { self.object = object; self.name = name } }
public typealias objc_property_t = OpaquePointer
public typealias Ivar = OpaquePointer

public func objc_getClass(_ name: UnsafePointer<CChar>) -> Any! { NSClassFromString(String(cString: name)) }
public func object_getClass(_ object: Any?) -> AnyClass? { object.map { type(of: $0 as AnyObject) } }
public func class_getName(_ type: AnyClass?) -> UnsafePointer<CChar> {
    // The runtime's names live as long as the program, so these do too.
    let name = type.map(NSStringFromClass) ?? "nil"
    return names.withLock { known in
        if let old = known[name] { return old }
        let new = Name(UnsafePointer(strdup(name)!)); known[name] = new
        return new
    }.text
}
public func object_getClassName(_ object: Any?) -> UnsafePointer<CChar> { class_getName(object_getClass(object)) }
/// Objects made in Swift keep their class, except for bundles, whose texts apps replace this way. The new class can't add anything stored.
@discardableResult public func object_setClass(_ object: Any?, _ type: AnyClass) -> AnyClass? {
    let old: AnyClass? = object_getClass(object)
    if let bundle = object as? Bundle, type is Bundle.Type, class_getInstanceSize(type) == class_getInstanceSize(old) {
        Unmanaged.passUnretained(bundle).toOpaque().storeBytes(of: unsafeBitCast(type, to: UnsafeRawPointer.self), as: UnsafeRawPointer.self)
    }
    return old
}
/// Classes can't be made while an app runs, so there is never a new one.
public func objc_allocateClassPair(_ superclass: AnyClass?, _ name: UnsafePointer<CChar>, _ extraBytes: Int) -> AnyClass? { nil }
public func objc_registerClassPair(_ type: AnyClass) {}
public func objc_disposeClassPair(_ type: AnyClass) {}
public func imp_implementationWithBlock(_ block: Any) -> IMP { IMP(object: block as AnyObject, name: "") }
@discardableResult public func imp_removeBlock(_ implementation: IMP) -> Bool { false }
public func class_getSuperclass(_ type: AnyClass?) -> AnyClass? { type.flatMap { _getSuperclass($0) } }

// Generic, because Selector belongs to the UIKit module.
public func class_getInstanceMethod<S>(_ type: AnyClass?, _ name: S) -> Method? { noMethods(type, name); return nil }
public func class_getClassMethod<S>(_ type: AnyClass?, _ name: S) -> Method? { noMethods(type, name); return nil }
public func class_getMethodImplementation<S>(_ type: AnyClass?, _ name: S) -> IMP? { nil }
@discardableResult public func class_addMethod<S>(_ type: AnyClass?, _ name: S, _ implementation: IMP, _ types: UnsafePointer<CChar>?) -> Bool { noMethods(type, name); return false }
@discardableResult public func class_replaceMethod<S>(_ type: AnyClass?, _ name: S, _ implementation: IMP, _ types: UnsafePointer<CChar>?) -> IMP? { nil }
public func class_getProperty(_ type: AnyClass?, _ name: UnsafePointer<CChar>) -> objc_property_t? { nil }
public func property_getName(_ property: objc_property_t) -> UnsafePointer<CChar> { sel_empty }
public func property_getAttributes(_ property: objc_property_t) -> UnsafePointer<CChar>? { nil }
private nonisolated(unsafe) let sel_empty = UnsafePointer(strdup("")!)
public func class_copyPropertyList(_ type: AnyClass?, _ count: UnsafeMutablePointer<UInt32>?) -> UnsafeMutablePointer<objc_property_t>? { count?.pointee = 0; return nil }
public func class_copyMethodList(_ type: AnyClass?, _ count: UnsafeMutablePointer<UInt32>?) -> UnsafeMutablePointer<Method>? { count?.pointee = 0; return nil }

/// Says once why an app's own trick with methods has no effect.
private func noMethods<S>(_ type: AnyClass?, _ name: S) {
    guard !(said.withLock { before in defer { before = true }; return before }) else { return }
    FileHandle.standardError.write(Data("tapsim: this app looks up \(type.map { "\($0)" } ?? "nil").\(name) to add or swap methods while it runs. Swift on Linux can't do that, so such methods stay as they are.\n".utf8))
}
private let said = Mutex(false)
// Nobody can have a method to pass to these.
public func method_getImplementation(_ method: Method) -> IMP { IMP(object: NSNull(), name: "") }
public func method_getTypeEncoding(_ method: Method) -> UnsafePointer<CChar>? { nil }
@discardableResult public func method_setImplementation(_ method: Method, _ implementation: IMP) -> IMP { method_getImplementation(method) }
public func method_exchangeImplementations(_ first: Method, _ second: Method) {}

private struct Name: @unchecked Sendable { let text: UnsafePointer<CChar>; init(_ text: UnsafePointer<CChar>) { self.text = text } }
private final class Names: @unchecked Sendable {
    private let lock = NSLock()
    private var known: [String: Name] = [:]
    func withLock(_ body: (inout [String: Name]) -> Name) -> Name { lock.withLock { body(&known) } }
}
private let names = Names()

// simbuild writes these for `type.isSubclass(of:)` and `type.superclass()`, which only NSObject's classes have in Swift.
public func simulatorIsSubclass(_ type: AnyClass, of other: AnyClass) -> Bool {
    var at: AnyClass? = type
    while let c = at { if c == other { return true }; at = _getSuperclass(c) }
    return false
}
@_disfavoredOverload public func simulatorIsSubclass(_ type: AnyClass?, of other: AnyClass) -> Bool? { type.map { simulatorIsSubclass($0, of: other) } }
public func simulatorSuperclass(_ type: AnyClass?) -> AnyClass? { type.flatMap { _getSuperclass($0) } }
