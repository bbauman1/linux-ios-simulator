import Foundation

public protocol DynamicProperty {
    mutating func update()
}
extension DynamicProperty {
    public mutating func update() {}
}

/// A property wrapper that keeps something in the node between view values.
@MainActor
protocol StoredProperty {
    mutating func install(_ slot: PropertySlot, node: EvaluatingNode, env: EnvironmentValues)
}

/// Marks an internal box whose fields should be searched even though they are not dynamic
/// properties themselves, such as a user's ButtonStyle.
protocol DynamicPropertyBox: DynamicProperty {}

/// Persistent storage for one property of one node.
@MainActor
final class PropertySlot {
    var object: AnyObject?
    var environmentIsCurrent: ((EnvironmentValues) -> Bool)?
    var nested: PropertyStore?
}

@MainActor
final class PropertyStore {
    private var slots: [Int: PropertySlot] = [:]

    func install<T>(into value: inout T, node: EvaluatingNode, env: EnvironmentValues) {
        withUnsafeMutablePointer(to: &value) {
            install(type: T.self, at: UnsafeMutableRawPointer($0), node: node, env: env, searchAll: false)
        }
    }

    private func install(type: Any.Type, at base: UnsafeMutableRawPointer, node: EvaluatingNode, env: EnvironmentValues, searchAll: Bool) {
        for field in FieldAccess.fields(of: type) {
            if field.mayBeDynamic, let property = field.type as? any DynamicProperty.Type {
                let slot = slot(at: field.offset)
                func open<P: DynamicProperty>(_: P.Type) {
                    let pointer = (base + field.offset).assumingMemoryBound(to: P.self)
                    if var stored = pointer.pointee as? any StoredProperty {
                        stored.install(slot, node: node, env: env)
                        pointer.pointee = stored as! P
                    } else {
                        nestedStore(slot).install(type: P.self, at: base + field.offset, node: node, env: env,
                                                  searchAll: P.self is any DynamicPropertyBox.Type)
                        pointer.pointee.update()
                    }
                }
                open(property)
            } else if searchAll || field.mayBeGesture && field.type is any Gesture.Type, FieldAccess.isStruct(field.type) {
                nestedStore(slot(at: field.offset))
                    .install(type: field.type, at: base + field.offset, node: node, env: env, searchAll: false)
            }
        }
    }

    private func slot(at offset: Int) -> PropertySlot {
        if let slot = slots[offset] { return slot }
        let slot = PropertySlot()
        slots[offset] = slot
        return slot
    }
    private func nestedStore(_ slot: PropertySlot) -> PropertyStore {
        if let store = slot.nested { return store }
        let store = PropertyStore()
        slot.nested = store
        return store
    }

    func environmentChanged(_ env: EnvironmentValues) -> Bool {
        slots.values.contains {
            $0.environmentIsCurrent?(env) == false || $0.nested?.environmentChanged(env) == true
        }
    }

    func unmount() {
        for slot in slots.values { slot.nested?.unmount(); (slot.object as? StateLocationBase)?.ownerHasLeft() }
        slots = [:]
    }
}
