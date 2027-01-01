import Foundation

/// The old-style property list syntax that `project.pbxproj` uses.
public indirect enum PlistValue: Equatable, Sendable {
    case string(String)
    case array([PlistValue])
    case dictionary([String: PlistValue])

    public var string: String? { if case .string(let value) = self { return value }; return nil }
    public var array: [PlistValue]? { if case .array(let value) = self { return value }; return nil }
    public var dictionary: [String: PlistValue]? { if case .dictionary(let value) = self { return value }; return nil }
    public var strings: [String] {
        switch self {
        case .string(let value): return [value]
        case .array(let values): return values.compactMap(\.string)
        case .dictionary: return []
        }
    }
}

public struct OpenStepPlistParser {
    private let bytes: [UInt8]
    private var index = 0

    public static func parse(_ data: Data) throws -> PlistValue {
        // Some tools write projects as XML, which Xcode reads too.
        if data.starts(with: Data("<?xml".utf8)) { return plain(try PropertyListSerialization.propertyList(from: data, format: nil)) }
        var parser = OpenStepPlistParser(bytes: [UInt8](data))
        let value = try parser.value()
        try parser.skipSpace()
        guard parser.index == parser.bytes.count else { throw parser.error("unexpected text after the end") }
        return value
    }

    private static func plain(_ value: Any) -> PlistValue {
        switch value {
        case let entries as [String: Any]: .dictionary(entries.mapValues(plain))
        case let items as [Any]: .array(items.map(plain))
        default: .string("\(value)")
        }
    }

    private init(bytes: [UInt8]) {
        self.bytes = bytes
        if bytes.starts(with: [0xEF, 0xBB, 0xBF]) { index = 3 }
    }

    private func error(_ message: String) -> SimBuildError {
        let line = bytes[..<min(index, bytes.count)].reduce(1) { $1 == 10 ? $0 + 1 : $0 }
        return SimBuildError("line \(line): \(message)")
    }

    private func peek(_ offset: Int = 0) -> UInt8? {
        index + offset < bytes.count ? bytes[index + offset] : nil
    }

    private mutating func skipSpace() throws {
        while let byte = peek() {
            if byte == 32 || (9...13).contains(byte) { index += 1 }
            else if byte == UInt8(ascii: "/"), peek(1) == UInt8(ascii: "/") {
                while let next = peek(), next != 10 { index += 1 }
            } else if byte == UInt8(ascii: "/"), peek(1) == UInt8(ascii: "*") {
                index += 2
                while !(peek() == UInt8(ascii: "*") && peek(1) == UInt8(ascii: "/")) {
                    guard peek() != nil else { throw error("unterminated comment") }
                    index += 1
                }
                index += 2
            } else { return }
        }
    }

    private mutating func expect(_ character: Character) throws {
        try skipSpace()
        guard peek() == character.asciiValue else { throw error("expected '\(character)'") }
        index += 1
    }

    private mutating func value() throws -> PlistValue {
        try skipSpace()
        switch peek() {
        case UInt8(ascii: "{"):
            index += 1
            var result: [String: PlistValue] = [:]
            while true {
                try skipSpace()
                if peek() == UInt8(ascii: "}") { index += 1; return .dictionary(result) }
                let key = try text()
                try expect("=")
                result[key] = try value()
                try expect(";")
            }
        case UInt8(ascii: "("):
            index += 1
            var result: [PlistValue] = []
            while true {
                try skipSpace()
                if peek() == UInt8(ascii: ")") { index += 1; return .array(result) }
                result.append(try value())
                try skipSpace()
                if peek() == UInt8(ascii: ",") { index += 1 }
                else if peek() != UInt8(ascii: ")") { throw error("expected ',' or ')'") }
            }
        case UInt8(ascii: "<"):
            let start = index
            while let byte = peek(), byte != UInt8(ascii: ">") { _ = byte; index += 1 }
            guard peek() != nil else { throw error("unterminated data") }
            index += 1
            return .string(String(decoding: bytes[start..<index], as: UTF8.self))
        case nil: throw error("unexpected end of file")
        default: return .string(try text())
        }
    }

    private mutating func text() throws -> String {
        guard let first = peek() else { throw error("unexpected end of file") }
        guard first == UInt8(ascii: "\"") || first == UInt8(ascii: "'") else {
            let start = index
            while let byte = peek(), Self.isBare(byte) { index += 1 }
            guard index > start else { throw error("unexpected '\(Character(UnicodeScalar(first)))'") }
            return String(decoding: bytes[start..<index], as: UTF8.self)
        }
        index += 1
        var result: [UInt8] = []
        while let byte = peek() {
            index += 1
            if byte == first { return String(decoding: result, as: UTF8.self) }
            guard byte == UInt8(ascii: "\\"), let escaped = peek() else { result.append(byte); continue }
            index += 1
            switch escaped {
            case UInt8(ascii: "n"): result.append(10)
            case UInt8(ascii: "t"): result.append(9)
            case UInt8(ascii: "r"): result.append(13)
            case UInt8(ascii: "a"): result.append(7)
            case UInt8(ascii: "b"): result.append(8)
            case UInt8(ascii: "f"): result.append(12)
            case UInt8(ascii: "v"): result.append(11)
            case UInt8(ascii: "U"):
                var units = [try hexUnit()]
                if (0xD800..<0xDC00).contains(units[0]), peek() == UInt8(ascii: "\\"), peek(1) == UInt8(ascii: "U") {
                    index += 2
                    units.append(try hexUnit())
                }
                result.append(contentsOf: Array(String(decoding: units, as: UTF16.self).utf8))
            case UInt8(ascii: "0")...UInt8(ascii: "7"):
                var value = UInt32(escaped - 48)
                var count = 1
                while count < 3, let digit = peek(), (48...55).contains(digit) {
                    value = value * 8 + UInt32(digit - 48)
                    index += 1
                    count += 1
                }
                if let scalar = UnicodeScalar(value) { result.append(contentsOf: Array(String(Character(scalar)).utf8)) }
            default: result.append(escaped)
            }
        }
        throw error("unterminated string")
    }

    private mutating func hexUnit() throws -> UInt16 {
        guard index + 4 <= bytes.count,
              let value = UInt16(String(decoding: bytes[index..<(index + 4)], as: UTF8.self), radix: 16)
        else { throw error("malformed \\U escape") }
        index += 4
        return value
    }

    private static func isBare(_ byte: UInt8) -> Bool {
        switch byte {
        case UInt8(ascii: "a")...UInt8(ascii: "z"), UInt8(ascii: "A")...UInt8(ascii: "Z"),
             UInt8(ascii: "0")...UInt8(ascii: "9"), 0x80...0xFF: return true
        default: return "_$/:.-+@~".utf8.contains(byte)
        }
    }
}
