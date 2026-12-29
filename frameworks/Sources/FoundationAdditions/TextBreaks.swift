@_implementationOnly import CLocalized
import Foundation

public enum _TextPart: Sendable { case word, number, between }
/// Splits text into words and what is between them, or into sentences. For NaturalLanguage.
public func _textBreaks(_ text: Substring, words: Bool) -> [(range: Range<String.Index>, kind: _TextPart)] {
  let units = Array(text.utf16)
  var ends = [Int32](repeating: 0, count: units.count), kinds = ends
  let count = Int(sim_text_breaks(words, units, Int32(units.count), &ends, &kinds, Int32(units.count)))
  var at = text.startIndex, offset = 0, result: [(range: Range<String.Index>, kind: _TextPart)] = []
  for i in 0..<count {
    let end = text.utf16.index(at, offsetBy: Int(ends[i]) - offset)
    result.append((at..<end, kinds[i] >= 200 ? .word : kinds[i] >= 100 ? .number : .between))
    at = end; offset = Int(ends[i])
  }
  return result
}
