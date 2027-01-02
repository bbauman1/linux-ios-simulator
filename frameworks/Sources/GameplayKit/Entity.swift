@_exported import Foundation

open class GKComponent: NSObject, NSCopying {
    public fileprivate(set) weak var entity: GKEntity?
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init() }
    open func didAddToEntity() {}
    open func willRemoveFromEntity() {}
    open func update(deltaTime seconds: TimeInterval) {}
    open func copy(with zone: NSZone? = nil) -> Any { self }
}

open class GKEntity: NSObject {
    /// One of each class, in the order they were added.
    public private(set) var components: [GKComponent] = []
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init() }

    open func update(deltaTime seconds: TimeInterval) { for component in components { component.update(deltaTime: seconds) } }
    open func addComponent(_ component: GKComponent) {
        remove { type(of: $0) == type(of: component) }
        component.entity?.remove { $0 === component }
        components.append(component)
        component.entity = self
        component.didAddToEntity()
    }
    open func component<T: GKComponent>(ofType componentClass: T.Type) -> T? { components.first { type(of: $0) == componentClass } as? T }
    open func removeComponent<T: GKComponent>(ofType componentClass: T.Type) { remove { type(of: $0) == componentClass } }

    func _remove(_ componentClass: AnyClass) { remove { type(of: $0) == componentClass } }
    private func remove(_ matches: (GKComponent) -> Bool) {
        guard let index = components.firstIndex(where: matches) else { return }
        components[index].willRemoveFromEntity()
        components.remove(at: index).entity = nil
    }
}

open class GKComponentSystem<ComponentType: GKComponent>: NSObject {
    public let componentClass: AnyClass
    public private(set) var components: [ComponentType] = []

    public override init() { componentClass = ComponentType.self; super.init() }
    public init(componentClass cls: AnyClass) { componentClass = cls; super.init() }
    open func classForGenericArgument(at index: Int) -> AnyClass { ComponentType.self }
    open subscript(index: Int) -> ComponentType { components[index] }

    private func fits(_ component: GKComponent) -> Bool { type(of: component) == componentClass }
    open func addComponent(_ component: ComponentType) {
        precondition(fits(component), "The component is a \(type(of: component)), and this system holds \(componentClass)")
        if !components.contains(where: { $0 === component }) { components.append(component) }
    }
    open func addComponent(foundIn entity: GKEntity) { entity.components.first(where: fits).map { addComponent($0 as! ComponentType) } }
    open func removeComponent(_ component: ComponentType) { components.removeAll { $0 === component } }
    open func removeComponent(foundIn entity: GKEntity) { entity.components.first(where: fits).map { removeComponent($0 as! ComponentType) } }
    open func update(deltaTime seconds: TimeInterval) { for component in components { component.update(deltaTime: seconds) } }
}
