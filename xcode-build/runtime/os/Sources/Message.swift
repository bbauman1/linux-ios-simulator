import Foundation

/// Text for a log entry. Everything is shown except values marked sensitive, because this is a developer's own machine.
public struct OSLogMessage: ExpressibleByStringInterpolation, ExpressibleByStringLiteral {
    let text: String
    public init(stringLiteral value: String) { text = value }
    public init(stringInterpolation: OSLogInterpolation) { text = stringInterpolation.text }
}

public struct OSLogPrivacy {
    public enum Mask { case hash, none }
    var isSensitive = false

    public static var `public`: OSLogPrivacy { OSLogPrivacy() }
    public static var `private`: OSLogPrivacy { OSLogPrivacy() }
    public static var sensitive: OSLogPrivacy { OSLogPrivacy(isSensitive: true) }
    public static var auto: OSLogPrivacy { OSLogPrivacy() }
    public static func `private`(mask: Mask) -> OSLogPrivacy { .private }
    public static func sensitive(mask: Mask) -> OSLogPrivacy { .sensitive }
    public static func auto(mask: Mask) -> OSLogPrivacy { .auto }
}

public struct OSLogStringAlignment {
    var columns = 0
    var isRight = true

    public static var none: OSLogStringAlignment { OSLogStringAlignment() }
    public static func right(columns: @autoclosure () -> Int) -> OSLogStringAlignment { OSLogStringAlignment(columns: columns()) }
    public static func left(columns: @autoclosure () -> Int) -> OSLogStringAlignment { OSLogStringAlignment(columns: columns(), isRight: false) }

    func apply(_ text: String) -> String {
        let padding = String(repeating: " ", count: max(0, columns - text.count))
        return isRight ? padding + text : text + padding
    }
}

public struct OSLogIntegerFormatting {
    var radix = 10
    var prefix = ""
    var uppercase = false
    var explicitPositiveSign = false
    var minDigits = 0

    public static var decimal: OSLogIntegerFormatting { OSLogIntegerFormatting() }
    public static func decimal(explicitPositiveSign: Bool = false) -> OSLogIntegerFormatting {
        OSLogIntegerFormatting(explicitPositiveSign: explicitPositiveSign)
    }
    public static func decimal(explicitPositiveSign: Bool = false, minDigits: @autoclosure () -> Int) -> OSLogIntegerFormatting {
        OSLogIntegerFormatting(explicitPositiveSign: explicitPositiveSign, minDigits: minDigits())
    }
    public static var hex: OSLogIntegerFormatting { OSLogIntegerFormatting(radix: 16) }
    public static func hex(explicitPositiveSign: Bool = false, includePrefix: Bool = false, uppercase: Bool = false) -> OSLogIntegerFormatting {
        OSLogIntegerFormatting(radix: 16, prefix: includePrefix ? "0x" : "", uppercase: uppercase, explicitPositiveSign: explicitPositiveSign)
    }
    public static func hex(explicitPositiveSign: Bool = false, includePrefix: Bool = false, uppercase: Bool = false,
                           minDigits: @autoclosure () -> Int) -> OSLogIntegerFormatting {
        OSLogIntegerFormatting(radix: 16, prefix: includePrefix ? "0x" : "", uppercase: uppercase,
                               explicitPositiveSign: explicitPositiveSign, minDigits: minDigits())
    }
    public static var octal: OSLogIntegerFormatting { OSLogIntegerFormatting(radix: 8) }

    func apply(_ value: some FixedWidthInteger) -> String {
        let digits = String(value.magnitude, radix: radix, uppercase: uppercase)
        let sign = value < 0 ? "-" : (explicitPositiveSign ? "+" : "")
        return sign + prefix + String(repeating: "0", count: max(0, minDigits - digits.count)) + digits
    }
}

public struct OSLogFloatFormatting {
    var conversion = "f"
    var precision: Int? = nil
    var explicitPositiveSign = false

    public static var fixed: OSLogFloatFormatting { OSLogFloatFormatting() }
    public static func fixed(precision: @autoclosure () -> Int, explicitPositiveSign: Bool = false, uppercase: Bool = false) -> OSLogFloatFormatting {
        OSLogFloatFormatting(conversion: uppercase ? "F" : "f", precision: precision(), explicitPositiveSign: explicitPositiveSign)
    }
    public static var exponential: OSLogFloatFormatting { OSLogFloatFormatting(conversion: "e") }
    public static func exponential(precision: @autoclosure () -> Int, explicitPositiveSign: Bool = false, uppercase: Bool = false) -> OSLogFloatFormatting {
        OSLogFloatFormatting(conversion: uppercase ? "E" : "e", precision: precision(), explicitPositiveSign: explicitPositiveSign)
    }
    public static var hybrid: OSLogFloatFormatting { OSLogFloatFormatting(conversion: "g") }
    public static func hybrid(precision: @autoclosure () -> Int, explicitPositiveSign: Bool = false, uppercase: Bool = false) -> OSLogFloatFormatting {
        OSLogFloatFormatting(conversion: uppercase ? "G" : "g", precision: precision(), explicitPositiveSign: explicitPositiveSign)
    }
    public static var hex: OSLogFloatFormatting { OSLogFloatFormatting(conversion: "a") }

    func apply(_ value: Double) -> String {
        String(format: "%" + (explicitPositiveSign ? "+" : "") + (precision.map { ".\(max(0, $0))" } ?? "") + conversion, value)
    }
}

public enum OSLogBoolFormat { case truth, answer }

public struct OSLogInterpolation: StringInterpolationProtocol {
    var text = ""

    public init(literalCapacity: Int, interpolationCount: Int) { text.reserveCapacity(literalCapacity + interpolationCount * 8) }

    public mutating func appendLiteral(_ literal: String) { text += literal }

    private mutating func add(_ value: String, _ align: OSLogStringAlignment, _ privacy: OSLogPrivacy) {
        text += align.apply(privacy.isSensitive ? "<sensitive>" : value)
    }

    public mutating func appendInterpolation(_ value: @autoclosure () -> some FixedWidthInteger, format: OSLogIntegerFormatting = .decimal,
                                             align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
        add(format.apply(value()), align, privacy)
    }
    public mutating func appendInterpolation(_ value: @autoclosure () -> Double, format: OSLogFloatFormatting = .fixed,
                                             align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
        add(format.apply(value()), align, privacy)
    }
    public mutating func appendInterpolation(_ value: @autoclosure () -> Float, format: OSLogFloatFormatting = .fixed,
                                             align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
        add(format.apply(Double(value())), align, privacy)
    }
    @_disfavoredOverload
    public mutating func appendInterpolation(_ value: @autoclosure () -> CGFloat, format: OSLogFloatFormatting = .fixed,
                                             align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
        add(format.apply(Double(value())), align, privacy)
    }
    public mutating func appendInterpolation(_ value: @autoclosure () -> Bool, format: OSLogBoolFormat = .truth, privacy: OSLogPrivacy = .auto) {
        let value = value()
        add(format == .truth ? "\(value)" : (value ? "YES" : "NO"), .none, privacy)
    }
    public mutating func appendInterpolation(_ value: @autoclosure () -> String, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
        add(value(), align, privacy)
    }
    @_disfavoredOverload
    public mutating func appendInterpolation(_ value: @autoclosure () -> some CustomStringConvertible, align: OSLogStringAlignment = .none,
                                             privacy: OSLogPrivacy = .auto) {
        add(value().description, align, privacy)
    }
    @_disfavoredOverload
    public mutating func appendInterpolation(_ value: @autoclosure () -> NSObject?, privacy: OSLogPrivacy = .auto) {
        add(value()?.description ?? "(null)", .none, privacy)
    }
    @_disfavoredOverload
    public mutating func appendInterpolation(_ value: @autoclosure () -> any Error, privacy: OSLogPrivacy = .auto) {
        add("\(value())", .none, privacy)
    }
    @_disfavoredOverload
    public mutating func appendInterpolation(_ value: @autoclosure () -> (any Error)?, privacy: OSLogPrivacy = .auto) {
        add(value().map { "\($0)" } ?? "(null)", .none, privacy)
    }
    @_disfavoredOverload
    public mutating func appendInterpolation(_ value: @autoclosure () -> NSObject?, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
        add(value()?.description ?? "(null)", align, privacy)
    }
    public mutating func appendInterpolation(_ value: @autoclosure () -> Any.Type, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
        add("\(value())", align, privacy)
    }
    public mutating func appendInterpolation(_ value: @autoclosure () -> UnsafeRawPointer, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
        add("\(value())", align, privacy)
    }
}
