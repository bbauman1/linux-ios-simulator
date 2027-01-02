import Foundation

// Ranges of a text are NSRange in Objective-C, and blocks stop through a pointer.
private func place(_ text: String?, _ range: NSRange) -> Range<String.Index> {
  let text = text ?? ""; if let it = Range(range, in: text) { return it }
  let all = text.utf16, from = all.index(text.startIndex, offsetBy: min(max(range.location, 0), all.count)); return from..<(all.index(from, offsetBy: max(range.length, 0), limitedBy: text.endIndex) ?? text.endIndex)
}
private func place(_ text: String?, _ range: Range<String.Index>) -> NSRange { NSRange(range, in: text ?? "") }
private func place(_ text: String?, _ index: Int) -> String.Index { place(text, NSRange(location: index, length: 0)).lowerBound }

extension NLTokenizer {
  @objc(tokenRangeAtIndex:) public func _tokenRange(_ index: Int) -> NSRange { place(string, tokenRange(at: place(string, index))) }
  @objc(tokenRangeForRange:) public func _tokenRange(_ range: NSRange) -> NSRange { place(string, tokenRange(for: place(string, range))) }
  @objc(tokensForRange:) public func _tokens(_ range: NSRange) -> [NSValue] { tokens(for: place(string, range)).map { NSValue(range: place(string, $0)) } }
  @objc(enumerateTokensInRange:usingBlock:) public func _enumerate(_ range: NSRange, _ block: (NSRange, NLTokenizerAttributes, UnsafeMutablePointer<ObjCBool>) -> Void) {
    enumerateTokens(in: place(string, range)) { var stop = ObjCBool(false); block(place(string, $0), $1, &stop); return !stop.boolValue }
  }
}
extension NLTagger {
  @objc(setLanguage:range:) public func _setLanguage(_ language: NLLanguage, _ range: NSRange) { setLanguage(language, range: place(string, range)) }
  @objc(tokenRangeAtIndex:unit:) public func _tokenRange(_ index: Int, _ unit: NLTokenUnit) -> NSRange { place(string, tokenRange(at: place(string, index), unit: unit)) }
  @objc(tokenRangeForRange:unit:) public func _tokenRange(_ range: NSRange, _ unit: NLTokenUnit) -> NSRange { place(string, tokenRange(for: place(string, range), unit: unit)) }
  @objc(tagAtIndex:unit:scheme:tokenRange:) public func _tag(_ index: Int, _ unit: NLTokenUnit, _ scheme: NLTagScheme, _ range: UnsafeMutablePointer<NSRange>?) -> NLTag? {
    let (tag, found) = tag(at: place(string, index), unit: unit, scheme: scheme); range?.pointee = place(string, found); return tag
  }
  @objc(tagsInRange:unit:scheme:options:tokenRanges:) public func _tags(_ range: NSRange, _ unit: NLTokenUnit, _ scheme: NLTagScheme, _ options: NLTaggerOptions, _ ranges: AutoreleasingUnsafeMutablePointer<NSArray?>?) -> [NLTag] {
    let all = tags(in: place(string, range), unit: unit, scheme: scheme, options: options); ranges?.pointee = all.map { NSValue(range: place(string, $0.1)) } as NSArray; return all.map { $0.0 ?? NLTag(rawValue: "") }
  }
  @objc(enumerateTagsInRange:unit:scheme:options:usingBlock:)
  public func _enumerate(_ range: NSRange, _ unit: NLTokenUnit, _ scheme: NLTagScheme, _ options: NLTaggerOptions, _ block: (NLTag?, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
    enumerateTags(in: place(string, range), unit: unit, scheme: scheme, options: options) { var stop = ObjCBool(false); block($0, place(string, $1), &stop); return !stop.boolValue }
  }
  @objc(tagHypothesesAtIndex:unit:scheme:maximumCount:tokenRange:)
  public func _hypotheses(_ index: Int, _ unit: NLTokenUnit, _ scheme: NLTagScheme, _ count: Int, _ range: UnsafeMutablePointer<NSRange>?) -> [String: NSNumber] {
    let (found, at) = tagHypotheses(at: place(string, index), unit: unit, scheme: scheme, maximumCount: count); range?.pointee = place(string, at); return found.mapValues { NSNumber(value: $0) }
  }
}
extension NLEmbedding {
  @objc(vectorForString:) public func _vector(_ string: String) -> [NSNumber]? { vector(for: string)?.map { NSNumber(value: $0) } }
  @objc(neighborsForString:maximumCount:distanceType:) public func _neighbors(_ string: String, _ count: Int, _ type: NLDistanceType) -> [String]? { neighbors(for: string, maximumCount: count, distanceType: type).map(\.0) }
}
