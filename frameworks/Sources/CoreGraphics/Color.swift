import Foundation

public enum CGColorSpaceModel: Int32, Sendable { case unknown = -1, monochrome, rgb, cmyk, lab, deviceN, indexed, pattern, XYZ }
public enum CGColorRenderingIntent: Int32, Sendable { case defaultIntent, absoluteColorimetric, relativeColorimetric, perceptual, saturation }

/// Gray, RGB and CMYK. Drawing happens in sRGB; of the wide spaces only Display P3 is converted, the others are treated as sRGB.
public final class CGColorSpace: Hashable, Sendable {
    public let model: CGColorSpaceModel
    let identifier: String
    public var name: CFString? { identifier as NSString }
    public var numberOfComponents: Int { model == .pattern ? baseColorSpace?.numberOfComponents ?? 0 : model == .monochrome ? 1 : model == .cmyk ? 4 : 3 }
    public var isWideGamutRGB: Bool { identifier.contains("P3") || identifier.contains("2020") }
    public var supportsOutput: Bool { model != .pattern }
    /// The space of the colors that a pattern without its own colors is drawn in
    public let baseColorSpace: CGColorSpace?
    /// Pass nil for patterns with their own colors.
    public init?(patternBaseSpace: CGColorSpace?) { identifier = "kCGColorSpacePattern"; model = .pattern; baseColorSpace = patternBaseSpace }

    init(_ identifier: String, _ model: CGColorSpaceModel) { self.identifier = identifier; self.model = model; baseColorSpace = nil }
    public convenience init?(name: CFString) {
        let name = name as String
        guard name.hasPrefix("kCGColorSpace") else { return nil }
        self.init(name, name.contains("Gray") ? .monochrome : name.contains("XYZ") ? .XYZ : name.contains("CMYK") ? .cmyk : .rgb)
    }
    /// Made once, because almost every color needs one of them.
    static let standard = CGColorSpace("kCGColorSpaceSRGB", .rgb), standardGray = CGColorSpace("kCGColorSpaceGenericGrayGamma2_2", .monochrome)
    public static func == (a: CGColorSpace, b: CGColorSpace) -> Bool { a.identifier == b.identifier && a.baseColorSpace == b.baseColorSpace }
    public func hash(into hasher: inout Hasher) { hasher.combine(identifier) }

    nonisolated(unsafe) public static let sRGB: CFString = "kCGColorSpaceSRGB"
    nonisolated(unsafe) public static let extendedSRGB: CFString = "kCGColorSpaceExtendedSRGB"
    nonisolated(unsafe) public static let linearSRGB: CFString = "kCGColorSpaceLinearSRGB"
    nonisolated(unsafe) public static let extendedLinearSRGB: CFString = "kCGColorSpaceExtendedLinearSRGB"
    nonisolated(unsafe) public static let displayP3: CFString = "kCGColorSpaceDisplayP3"
    nonisolated(unsafe) public static let adobeRGB1998: CFString = "kCGColorSpaceAdobeRGB1998"
    nonisolated(unsafe) public static let genericRGBLinear: CFString = "kCGColorSpaceGenericRGBLinear"
    nonisolated(unsafe) public static let genericGrayGamma2_2: CFString = "kCGColorSpaceGenericGrayGamma2_2"
    nonisolated(unsafe) public static let linearGray: CFString = "kCGColorSpaceLinearGray"
    nonisolated(unsafe) public static let extendedGray: CFString = "kCGColorSpaceExtendedGray"
    nonisolated(unsafe) public static let extendedLinearGray: CFString = "kCGColorSpaceExtendedLinearGray"
    nonisolated(unsafe) public static let extendedDisplayP3: CFString = "kCGColorSpaceExtendedDisplayP3"
    nonisolated(unsafe) public static let linearDisplayP3: CFString = "kCGColorSpaceLinearDisplayP3"
    nonisolated(unsafe) public static let extendedLinearDisplayP3: CFString = "kCGColorSpaceExtendedLinearDisplayP3"
    nonisolated(unsafe) public static let itur_2020: CFString = "kCGColorSpaceITUR_2020"
    nonisolated(unsafe) public static let itur_709: CFString = "kCGColorSpaceITUR_709"
    nonisolated(unsafe) public static let dcip3: CFString = "kCGColorSpaceDCIP3"
    nonisolated(unsafe) public static let genericXYZ: CFString = "kCGColorSpaceGenericXYZ"
    nonisolated(unsafe) public static let genericCMYK: CFString = "kCGColorSpaceGenericCMYK"
}
public func CGColorSpaceCreateDeviceRGB() -> CGColorSpace { CGColorSpace("kCGColorSpaceDeviceRGB", .rgb) }
public func CGColorSpaceCreateDeviceGray() -> CGColorSpace { CGColorSpace("kCGColorSpaceDeviceGray", .monochrome) }
public func CGColorSpaceCreateDeviceCMYK() -> CGColorSpace { CGColorSpace("kCGColorSpaceDeviceCMYK", .cmyk) }

public final class CGColor: Hashable, Sendable {
    private let space: CGColorSpace
    private let values: [CGFloat]  // alpha is last

    public let pattern: CGPattern?
    private init(_ space: CGColorSpace, _ values: [CGFloat], _ pattern: CGPattern? = nil) { self.space = space; self.values = values; self.pattern = pattern }
    public convenience init?(patternSpace space: CGColorSpace, pattern: CGPattern, components: UnsafePointer<CGFloat>) {
        guard space.model == .pattern else { return nil }
        self.init(space, Array(UnsafeBufferPointer(start: components, count: space.numberOfComponents + 1)), pattern)
    }
    func withComponents(_ body: (UnsafePointer<CGFloat>) -> Void) { values.withUnsafeBufferPointer { body($0.baseAddress!) } }
    public convenience init?(colorSpace: CGColorSpace, components: UnsafePointer<CGFloat>) {
        self.init(colorSpace, Array(UnsafeBufferPointer(start: components, count: colorSpace.numberOfComponents + 1)))
    }
    public convenience init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { self.init(srgbRed: red, green: green, blue: blue, alpha: alpha) }
    public convenience init(srgbRed: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {
        self.init(CGColorSpace.standard, [srgbRed, green, blue, alpha])
    }
    public convenience init(gray: CGFloat, alpha: CGFloat) { self.init(genericGrayGamma2_2Gray: gray, alpha: alpha) }
    public convenience init(genericGrayGamma2_2Gray gray: CGFloat, alpha: CGFloat) {
        self.init(CGColorSpace.standardGray, [gray, alpha])
    }
    public convenience init(genericCMYKCyan c: CGFloat, magenta: CGFloat, yellow: CGFloat, black: CGFloat, alpha: CGFloat) {
        self.init(CGColorSpace(name: CGColorSpace.genericCMYK)!, [c, magenta, yellow, black, alpha])
    }
    public static let black = CGColor(gray: 0, alpha: 1)
    public static let white = CGColor(gray: 1, alpha: 1)
    public static let clear = CGColor(gray: 0, alpha: 0)

    public var colorSpace: CGColorSpace? { space }
    public var components: [CGFloat]? { values }
    public var numberOfComponents: Int { values.count }
    public var alpha: CGFloat { values.last! }
    public func copy() -> CGColor? { self }
    public func copy(alpha: CGFloat) -> CGColor? { CGColor(space, values.dropLast() + [alpha], pattern) }
    public static func == (a: CGColor, b: CGColor) -> Bool { a.space == b.space && a.values == b.values && a.pattern == b.pattern }
    public func hash(into hasher: inout Hasher) { hasher.combine(values) }

    /// Red, green, blue and alpha in sRGB.
    var srgb: [Double] {
        let v = values.map(Double.init)
        switch space.model {
        case .monochrome: return [v[0], v[0], v[0], v[1]]
        case .cmyk: return v[0..<3].map { (1 - $0) * (1 - v[3]) } + [v[4]]
        default:
            guard space.identifier == "kCGColorSpaceDisplayP3" else { return v }
            let l = v.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            let out = [1.2249401 * l[0] - 0.2249404 * l[1], -0.0420569 * l[0] + 1.0420571 * l[1],
                       -0.0196376 * l[0] - 0.0786361 * l[1] + 1.0982735 * l[2]]
            return out.map { min(max($0 <= 0.0031308 ? $0 * 12.92 : 1.055 * pow($0, 1 / 2.4) - 0.055, 0), 1) } + [v[3]]
        }
    }
    /// To a gray or sRGB space. Other spaces return nil.
    public func converted(to target: CGColorSpace, intent: CGColorRenderingIntent, options: CFDictionary?) -> CGColor? {
        if target == space { return self }
        let c = srgb.map { CGFloat($0) }
        switch target.model {
        case .monochrome: return CGColor(target, [c[0] * 0.2126 + c[1] * 0.7152 + c[2] * 0.0722, c[3]])
        case .rgb where !target.isWideGamutRGB && !target.identifier.contains("Linear"): return CGColor(target, c)
        default: return nil
        }
    }
}

public struct CGGradientDrawingOptions: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let drawsBeforeStartLocation = Self(rawValue: 1)
    public static let drawsAfterEndLocation = Self(rawValue: 2)
}

public final class CGGradient: Hashable, Sendable {
    public static func == (a: CGGradient, b: CGGradient) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
    let colors: [[Double]]
    let locations: [Double]
    private init?(_ colors: [[Double]], _ locations: [Double]?) {
        guard !colors.isEmpty else { return nil }
        self.colors = colors
        self.locations = locations ?? colors.indices.map { colors.count == 1 ? 0 : Double($0) / Double(colors.count - 1) }
    }
    public convenience init?(colorsSpace space: CGColorSpace?, colors: CFArray, locations: UnsafePointer<CGFloat>?) {
        let list = colors.compactMap { ($0 as? CGColor)?.srgb }
        guard list.count == colors.count else { return nil }
        self.init(list, locations.map { p in list.indices.map { Double(p[$0]) } })
    }
    public convenience init?(colorSpace space: CGColorSpace, colorComponents: UnsafePointer<CGFloat>, locations: UnsafePointer<CGFloat>?, count: Int) {
        let n = space.numberOfComponents + 1
        self.init((0..<count).compactMap { CGColor(colorSpace: space, components: colorComponents + $0 * n)?.srgb }, locations.map { p in (0..<count).map { Double(p[$0]) } })
    }
}
