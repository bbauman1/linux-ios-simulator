import CoreML
import Foundation

/// Writes a Core ML model file, which is a protocol buffer: numbered fields with numbers, or with bytes that can be text or more fields.
struct Writer {
  private(set) var bytes: [UInt8] = []
  private mutating func varint(_ value: UInt64) { var rest = value; while rest > 127 { bytes.append(UInt8(rest & 127) | 128); rest >>= 7 }; bytes.append(UInt8(rest)) }
  mutating func int(_ field: Int, _ value: Int) { guard value != 0 else { return }; varint(UInt64(field << 3)); varint(UInt64(bitPattern: Int64(value))) }
  mutating func double(_ field: Int, _ value: Double) { varint(UInt64(field << 3 | 1)); withUnsafeBytes(of: value.bitPattern.littleEndian) { bytes += $0 } }
  mutating func raw(_ value: ArraySlice<UInt8>) { bytes += value }
  mutating func data(_ field: Int, _ value: [UInt8]) { varint(UInt64(field << 3 | 2)); varint(UInt64(value.count)); bytes += value }
  mutating func text(_ field: Int, _ value: String) { data(field, Array(value.utf8)) }
  mutating func doubles(_ field: Int, _ values: [Double]) { data(field, values.withUnsafeBytes(Array.init)) }
  mutating func floats(_ field: Int, _ values: [Float]) { data(field, values.withUnsafeBytes(Array.init)) }
  mutating func message(_ field: Int, _ body: (inout Writer) -> Void) { var inner = Writer(); body(&inner); data(field, inner.bytes) }
}

/// What goes into or comes out of a model
struct Port {
  enum Kind { case whole, number, text, numbers(Int), textScores, wholeScores, picture(Int) }
  var name: String, kind: Kind
  func write(_ out: inout Writer) {
    out.text(1, name)
    out.message(3) { type in
      switch kind {
      case .whole: type.message(1) { _ in }
      case .number: type.message(2) { _ in }
      case .text: type.message(3) { _ in }
      case .numbers(let count): type.message(5) { array in var shape = Writer(); shape.plain(count); array.data(1, shape.bytes); array.int(2, 65600) }
      case .picture(let side): type.message(4) { $0.int(1, side); $0.int(2, side); $0.int(3, 20) }
      case .wholeScores: type.message(6) { $0.message(1) { _ in } }
      case .textScores: type.message(6) { $0.message(2) { _ in } }
      }
    }
  }
}
/// The labels of a classifier: texts or whole numbers
enum Labels: Equatable {
  case texts([String]), wholes([Int])
  var count: Int { switch self { case .texts(let all): all.count; case .wholes(let all): all.count } }
  subscript(i: Int) -> AnyHashable { switch self { case .texts(let all): all[i]; case .wholes(let all): all[i] } }
  func write(_ out: inout Writer) {
    switch self {
    case .texts(let all): out.message(100) { list in for one in all { list.text(1, one) } }
    case .wholes(let all): out.message(101) { list in var run = Writer(); for one in all { run.plain(one) }; list.data(1, run.bytes) }
    }
  }
}
extension Writer { mutating func plain(_ value: Int) { varint(UInt64(bitPattern: Int64(value))) } }

/// One model file
func modelFile(inputs: [Port], outputs: [Port], predicted: String = "", scores: String = "", metadata: MLModelMetadata? = nil, language: String? = nil, field: Int, _ body: (inout Writer) -> Void) -> [UInt8] {
  var out = Writer(); out.int(1, 1)
  out.message(2) { about in
    for port in inputs { about.message(1, port.write) }
    for port in outputs { about.message(10, port.write) }
    if !predicted.isEmpty { about.text(11, predicted) }; if !scores.isEmpty { about.text(12, scores) }
    about.message(100) { m in
      if let metadata { m.text(1, metadata.shortDescription); m.text(2, metadata.version); m.text(3, metadata.author); if let license = metadata.license { m.text(4, license) } }
      for (key, value) in (metadata?.additional ?? [:]).merging(language.map { ["language": $0] } ?? [:], uniquingKeysWith: { a, _ in a }).sorted(by: { $0.key < $1.key }) { m.message(100) { $0.text(1, key); $0.text(2, value) } }
    }
  }
  out.message(field, body); return out.bytes
}
