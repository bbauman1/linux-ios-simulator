import Foundation

/// A number that grows with the text size the user chose.
@propertyWrapper public struct ScaledMetric<Value: BinaryFloatingPoint>: DynamicProperty {
    private let base: Value, style: Font.TextStyle
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.displayScale) private var scale
    public init(wrappedValue: Value, relativeTo textStyle: Font.TextStyle) { (base, style) = (wrappedValue, textStyle) }
    public init(wrappedValue: Value) { self.init(wrappedValue: wrappedValue, relativeTo: .body) }
    public var wrappedValue: Value {
        guard size != .large else { return base }
        let sizes = style.sizes, value = CGFloat(base) * sizes[size.rawValue] / sizes[DynamicTypeSize.large.rawValue]
        return Value((value * scale).rounded() / scale)
    }
}
extension ScaledMetric: Sendable where Value: Sendable {}
