import Foundation

#if SIM_OBJC_RUNTIME
/// `NSMapTable<Key, any MTLTexture>`. A protocol of Objective-C counts as a class, Metal's are Swift's here, so the source rewriter names this one.
public final class _MTLMapTable<Key: AnyObject, Value>: NSObject {
    private let table: NSMapTable<Key, AnyObject>
    public init(keyOptions: NSPointerFunctions.Options = [], valueOptions: NSPointerFunctions.Options = [], capacity: Int = 0) {
        table = NSMapTable(keyOptions: keyOptions, valueOptions: valueOptions, capacity: capacity)
    }
    public static func strongToStrongObjects() -> Self { Self(keyOptions: .strongMemory, valueOptions: .strongMemory) }
    public static func weakToStrongObjects() -> Self { Self(keyOptions: .weakMemory, valueOptions: .strongMemory) }
    public static func strongToWeakObjects() -> Self { Self(keyOptions: .strongMemory, valueOptions: .weakMemory) }
    public static func weakToWeakObjects() -> Self { Self(keyOptions: .weakMemory, valueOptions: .weakMemory) }
    public var count: Int { table.count }
    public func object(forKey key: Key?) -> Value? { key.flatMap { table.object(forKey: $0) as? Value } }
    public func setObject(_ value: Value?, forKey key: Key?) { if let key, let value { table.setObject(value as AnyObject, forKey: key) } }
    public func removeObject(forKey key: Key?) { if let key { table.removeObject(forKey: key) } }
    public func removeAllObjects() { table.removeAllObjects() }
}
#endif
