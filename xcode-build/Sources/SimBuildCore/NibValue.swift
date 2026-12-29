/// JSON of any shape, for compiled storyboards. See contracts/compiled-nibs.md.
public indirect enum NibValue: Encodable, Equatable, Sendable {
    case null, bool(Bool), int(Int), double(Double), string(String), array([NibValue]), object([String: NibValue])

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let value): try container.encode(value)
        case .int(let value): try container.encode(value)
        case .double(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        }
    }

    public subscript(_ key: String) -> NibValue? {
        if case .object(let values) = self { values[key] } else { nil }
    }

    public subscript(_ index: Int) -> NibValue? {
        if case .array(let values) = self, values.indices.contains(index) { values[index] } else { nil }
    }

    /// Whole numbers are written without a fraction, so that enums and counts read naturally.
    static func number(_ value: Double) -> NibValue {
        value == value.rounded() && abs(value) < 1e15 ? .int(Int(value)) : .double(value)
    }
}
