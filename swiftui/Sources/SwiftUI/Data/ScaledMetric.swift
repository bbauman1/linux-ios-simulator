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
        let value = CGFloat(base) * style.scale(at: size)
        return Value((value * scale).rounded() / scale)
    }
}
extension ScaledMetric: Sendable where Value: Sendable {}

extension Font.TextStyle {
    /// How much larger than usual things are that grow with this style: as much as its lines are, not its letters. The heights are in Apple's Human
    /// Interface Guidelines under "Typography". Measured on iOS 18.0 and 27.2 with four styles. Three are not as published there: 51 for the headline, 29 for the second caption and 36 for the title.
    func scale(at size: DynamicTypeSize) -> CGFloat {
        let lines: [CGFloat] = switch self {
        case .largeTitle: [38, 39, 40, 41, 43, 46, 48, 52, 57, 61, 66, 70]
        case .title: [31, 32, 33, 34, 36, 39, 41, 46, 51, 57, 62, 68]
        case .title2: [24, 25, 26, 28, 30, 32, 34, 41, 47, 52, 59, 66]
        case .title3: [22, 23, 24, 25, 28, 30, 32, 38, 44, 51, 58, 65]
        case .headline: [19, 20, 21, 22, 24, 26, 29, 34, 40, 48, 51, 62]
        case .callout: [18, 19, 20, 21, 23, 25, 28, 32, 39, 46, 52, 60]
        case .subheadline: [16, 18, 19, 20, 22, 24, 28, 31, 37, 43, 50, 58]
        case .footnote: [16, 16, 16, 18, 20, 22, 24, 29, 33, 40, 46, 52]
        case .caption: [13, 13, 13, 16, 19, 21, 23, 28, 32, 39, 44, 51]
        case .caption2: [13, 13, 13, 13, 18, 20, 22, 25, 29, 35, 41, 48]
        case .body: [19, 20, 21, 22, 24, 26, 29, 34, 40, 48, 56, 62]
        }
        return lines[size.rawValue] / lines[DynamicTypeSize.large.rawValue]
    }
}
