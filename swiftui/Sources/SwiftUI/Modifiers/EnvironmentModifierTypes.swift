// The types that `environment(_:_:)` and `transformEnvironment(_:transform:)` have at Apple's. Ours return others, but apps name these in signatures of their own.

public struct _EnvironmentKeyWritingModifier<Value>: ViewModifier {
    public var keyPath: WritableKeyPath<EnvironmentValues, Value>, value: Value
    nonisolated public init(keyPath: WritableKeyPath<EnvironmentValues, Value>, value: Value) { (self.keyPath, self.value) = (keyPath, value) }
    public func body(content: Content) -> some View { content.environment(keyPath, value) }
}
public struct _EnvironmentKeyTransformModifier<Value>: ViewModifier {
    public var keyPath: WritableKeyPath<EnvironmentValues, Value>, transform: (inout Value) -> Void
    nonisolated public init(keyPath: WritableKeyPath<EnvironmentValues, Value>, transform: @escaping (inout Value) -> Void) { (self.keyPath, self.transform) = (keyPath, transform) }
    public func body(content: Content) -> some View { content.transformEnvironment(keyPath, transform: transform) }
}
