import Foundation

private struct SliderThumbKey: EnvironmentKey { static var defaultValue: Visibility { .automatic } }
extension EnvironmentValues { var sliderThumbVisibility: Visibility { get { self[SliderThumbKey.self] } set { self[SliderThumbKey.self] = newValue } } }
extension Text {
    public struct WritingDirectionStrategy: Hashable, Sendable { let name: String; public static let `default` = Self(name: "default"), contentBased = Self(name: "contentBased"), layoutBased = Self(name: "layoutBased") }
}
extension View {
    nonisolated public func sliderThumbVisibility(_ visibility: Visibility) -> some View { environment(\.sliderThumbVisibility, visibility) }
    /// Texts always follow their content, as with `.contentBased`.
    nonisolated public func writingDirection(strategy: Text.WritingDirectionStrategy) -> some View { self }
    /// Leaves a view out of a group in the toolbar.
    @ViewBuilder nonisolated public func toolbarItemHidden(_ hidden: Bool = true) -> some View { if !hidden { self } }
    // Only menu commands and other windows would read these.
    nonisolated public func focusedObject<T: ObservableObject>(_ object: T) -> some View { self }
    nonisolated public func focusedObject<T: ObservableObject>(_ object: T?) -> some View { self }
    nonisolated public func focusedSceneObject<T: ObservableObject>(_ object: T) -> some View { self }
    nonisolated public func focusedSceneObject<T: ObservableObject>(_ object: T?) -> some View { self }
}
/// Always nil here, as `FocusedValue`.
@propertyWrapper public struct FocusedObject<ObjectType: ObservableObject>: DynamicProperty {
    nonisolated public init() {}
    public var wrappedValue: ObjectType? { nil }
    public var projectedValue: Wrapper? { nil }
    @dynamicMemberLookup public struct Wrapper {
        let object: ObjectType
        public subscript<T>(dynamicMember keyPath: ReferenceWritableKeyPath<ObjectType, T>) -> Binding<T> { Binding(get: { object[keyPath: keyPath] }, set: { object[keyPath: keyPath] = $0 }) }
    }
}
extension NavigationLink {
    /// Links that aren't detail links stay in their column. A phone has a single one.
    nonisolated public func isDetailLink(_ isDetailLink: Bool) -> some View { self }
}
public enum ShapeRole: Hashable, Sendable { case fill, stroke, separator }
/// The color of a text field's prompt.
public struct PlaceholderTextShapeStyle: PaintableStyle {
    nonisolated public init() {}
    func paint(in env: EnvironmentValues) -> Paint { .color(Color.placeholder.resolve(in: env)) }
}
/// The color of links.
public struct LinkShapeStyle: PaintableStyle {
    nonisolated public init() {}
    func paint(in env: EnvironmentValues) -> Paint { .color(Color.blue.resolve(in: env)) }
}
/// The color of what is selected, which is the tint.
public struct SelectionShapeStyle: PaintableStyle {
    nonisolated public init() {}
    func paint(in env: EnvironmentValues) -> Paint { TintShapeStyle().paint(in: env) }
}
extension ShapeStyle where Self == PlaceholderTextShapeStyle { public static var placeholder: Self { .init() } }
extension ShapeStyle where Self == LinkShapeStyle { public static var link: Self { .init() } }
extension ShapeStyle where Self == SelectionShapeStyle { public static var selection: Self { .init() } }

/// Which of the shorter wordings of a text to show. The first and longest is always shown.
public protocol TextVariantPreference {}
public struct FixedTextVariant: TextVariantPreference, Sendable { nonisolated public init() {} }
public struct SizeDependentTextVariant: TextVariantPreference, Sendable { nonisolated public init() {} }
extension TextVariantPreference where Self == FixedTextVariant { public static var fixed: Self { .init() } }
extension TextVariantPreference where Self == SizeDependentTextVariant { public static var sizeDependent: Self { .init() } }
extension View { nonisolated public func textVariant<V: TextVariantPreference>(_ preference: V) -> some View { self } }

public struct ScrollInputKind: Hashable, Sendable { let name: String; public static let handGestureShortcut = Self(name: "handGestureShortcut"), look = Self(name: "look") }
public struct ScrollInputBehavior: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), enabled = Self(name: "enabled"), disabled = Self(name: "disabled") }
extension View {
    /// A phone has none of these inputs.
    nonisolated public func scrollInputBehavior(_ behavior: ScrollInputBehavior, for input: ScrollInputKind) -> some View { self }
}
