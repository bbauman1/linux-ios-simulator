import Foundation

public enum CSVType: Hashable, Sendable { case integer, boolean, float, double, date, string, data }
public enum JSONType: Hashable, Sendable { case integer, boolean, double, date, string, array, object }

public enum CSVReadingError: LocalizedError, CustomStringConvertible, Sendable {
  case badEncoding(row: Int, column: Int, cellContents: Data), failedToParse(row: Int, column: Int, type: CSVType, cellContents: Data), misplacedQuote(row: Int, column: Int), missingColumn(columnName: String), unsupportedEncoding(String), wrongNumberOfColumns(row: Int, columns: Int, expected: Int), outOfBounds(requested: Int, actual: Int), unsupportedColumnType(columnIndex: Int, columnName: String, type: String)
  public var row: Int { switch self { case .badEncoding(let row, _, _), .failedToParse(let row, _, _, _), .misplacedQuote(let row, _), .wrongNumberOfColumns(let row, _, _): row; default: 0 } }
  public var column: Int? { switch self { case .badEncoding(_, let column, _), .failedToParse(_, let column, _, _), .misplacedQuote(_, let column): column; case .unsupportedColumnType(let column, _, _): column; default: nil } }
  public var description: String {
    switch self {
    case .badEncoding(let row, let column, _): "Bad encoding at row \(row), column \(column)."
    case .failedToParse(let row, let column, let type, let cell): "Failed to parse '\(String(decoding: cell, as: UTF8.self))' as \(type) at row \(row), column \(column)."
    case .misplacedQuote(let row, let column): "Misplaced quote at row \(row), column \(column)."
    case .missingColumn(let name): "Missing column '\(name)'."
    case .unsupportedEncoding(let text): "Unsupported encoding: \(text)."
    case .wrongNumberOfColumns(let row, let count, let expected): "Expected \(expected) columns but found \(count) at row \(row)."
    case .outOfBounds(let requested, let actual): "Row \(requested) is out of bounds; there are \(actual) rows."
    case .unsupportedColumnType(_, let name, let type): "Column '\(name)' has the unsupported type \(type)."
    }
  }
  public var errorDescription: String? { description }
}
public enum CSVWritingError: Error, Sendable { case badEncoding(row: Int, column: String, Data); public var row: Int { if case .badEncoding(let row, _, _) = self { row } else { 0 } }; public var column: String? { if case .badEncoding(_, let column, _) = self { column } else { nil } } }
public enum JSONReadingError: LocalizedError, @unchecked Sendable {
  case unsupportedStructure, incompatibleValues(column: String), failedToParse(row: Int, column: String, type: JSONType, contents: String), wrongType(row: Int, column: String, expectedType: JSONType, value: Any)
  public var errorDescription: String? { switch self { case .unsupportedStructure: "The JSON isn't a list of objects."; case .incompatibleValues(let column): "Column '\(column)' has values of different types."; case .failedToParse(let row, let column, let type, let text): "Failed to parse '\(text)' as \(type) at row \(row), column '\(column)'."; case .wrongType(let row, let column, let type, _): "The value at row \(row), column '\(column)' isn't of the type \(type)." } }
}
public enum SFrameReadingError: LocalizedError, Sendable { case missingArchive, unsupportedArchive(String), unsupportedLayout(String), unsupportedType(Int), missingColumn(String), badArchive(String), badEncoding(String); public var errorDescription: String? { "SFrame files can't be read here." } }

private func isoDate(_ text: String) -> Date? { guard text.count >= 10, text.first?.isNumber == true else { return nil }; if let date = try? Date(text, strategy: .iso8601) { return date }; return try? Date(text, strategy: Date.ISO8601FormatStyle().year().month().day()) }

public struct CSVReadingOptions: @unchecked Sendable {
  public var hasHeaderRow: Bool, nilEncodings: Set<String>, trueEncodings: Set<String>, falseEncodings: Set<String>, floatingPointType: CSVType, ignoresEmptyLines: Bool, usesQuoting: Bool, usesEscaping: Bool, delimiter: Character, escapeCharacter: Character
  public var dateParsers: [(String) -> Date?] = [isoDate]
  public init(hasHeaderRow: Bool = true, nilEncodings: Set<String> = ["", "#N/A", "#N/A N/A", "#NA", "N/A", "NA", "NULL", "n/a", "nil", "null"], trueEncodings: Set<String> = ["1", "True", "TRUE", "true"], falseEncodings: Set<String> = ["0", "False", "FALSE", "false"], floatingPointType: CSVType = .double, ignoresEmptyLines: Bool = true, usesQuoting: Bool = true, usesEscaping: Bool = false, delimiter: Character = ",", escapeCharacter: Character = "\\") {
    self.hasHeaderRow = hasHeaderRow; self.nilEncodings = nilEncodings; self.trueEncodings = trueEncodings; self.falseEncodings = falseEncodings; self.floatingPointType = floatingPointType; self.ignoresEmptyLines = ignoresEmptyLines; self.usesQuoting = usesQuoting; self.usesEscaping = usesEscaping; self.delimiter = delimiter; self.escapeCharacter = escapeCharacter
  }
  public mutating func addDateParseStrategy<T: ParseStrategy>(_ strategy: T) where T.ParseInput == String, T.ParseOutput == Date { dateParsers.append { try? strategy.parse($0) } }
}
public struct JSONReadingOptions: @unchecked Sendable { public var dateParsers: [(String) -> Date?] = [isoDate]; public init() {}; public mutating func addDateParseStrategy<T: ParseStrategy>(_ strategy: T) where T.ParseInput == String, T.ParseOutput == Date { dateParsers.append { try? strategy.parse($0) } } }
public struct CSVWritingOptions: @unchecked Sendable {
  public var includesHeader = true, dateFormat: String?, nilEncoding = "", trueEncoding = "true", falseEncoding = "false", newline = "\n", delimiter: Character = ",", dateFormatter: (Date) -> String = { $0.formatted(.iso8601) }
  public init() {}
  public init(includesHeader: Bool = true, dateFormat: String?, nilEncoding: String = "", trueEncoding: String = "true", falseEncoding: String = "false", newline: String = "\n", delimiter: Character = ",") { self.init(includesHeader: includesHeader, nilEncoding: nilEncoding, trueEncoding: trueEncoding, falseEncoding: falseEncoding, newline: newline, delimiter: delimiter); self.dateFormat = dateFormat; if let dateFormat { dateFormatter = { let new = DateFormatter(); new.locale = Locale(identifier: "en_US_POSIX"); new.dateFormat = dateFormat; return new.string(from: $0) } } }
  public init(includesHeader: Bool = true, nilEncoding: String = "", trueEncoding: String = "true", falseEncoding: String = "false", newline: String = "\n", delimiter: Character = ",") { self.includesHeader = includesHeader; self.nilEncoding = nilEncoding; self.trueEncoding = trueEncoding; self.falseEncoding = falseEncoding; self.newline = newline; self.delimiter = delimiter }
}
public struct JSONWritingOptions: @unchecked Sendable { public var prettyPrint = false, sortKeys = false, dateFormatter: (Date) -> String = { $0.formatted(.iso8601) }; public init() {} }

extension DataFrame {
  public init(contentsOfCSVFile url: URL, columns: [String]? = nil, rows: Range<Int>? = nil, types: [String: CSVType] = [:], options: CSVReadingOptions = .init()) throws { try self.init(csvData: Data(contentsOf: url), columns: columns, rows: rows, types: types, options: options) }
  /// Reads by bytes, because quotes, separators and line ends are ASCII in UTF-8
  public init(csvData data: Data, columns wanted: [String]? = nil, rows range: Range<Int>? = nil, types: [String: CSVType] = [:], options how: CSVReadingOptions = .init()) throws {
    self.init(); var bytes = Array(data); if bytes.starts(with: [0xEF, 0xBB, 0xBF]) { bytes.removeFirst(3) }
    guard let comma = how.delimiter.asciiValue, let back = how.escapeCharacter.asciiValue else { throw CSVReadingError.unsupportedEncoding("The separator must be ASCII") }
    var lines: [[(bytes: [UInt8], quoted: Bool)]] = [], line: [(bytes: [UInt8], quoted: Bool)] = [], cell: [UInt8] = [], quoted = false, inside = false, i = 0
    func endLine() { line.append((cell, quoted)); cell = []; quoted = false; if !(how.ignoresEmptyLines && line.count == 1 && line[0].bytes.isEmpty && !line[0].quoted) { lines.append(line) }; line = [] }
    while i < bytes.count {
      let c = bytes[i]
      if inside { if c == 0x22 { if i + 1 < bytes.count, bytes[i + 1] == 0x22 { cell.append(0x22); i += 1 } else { inside = false } } else if how.usesEscaping, c == back, i + 1 < bytes.count { i += 1; cell.append(Self.escape(bytes[i])) } else { cell.append(c) } }
      else if how.usesQuoting, c == 0x22 { guard cell.allSatisfy({ $0 == 0x20 }), !quoted else { throw CSVReadingError.misplacedQuote(row: lines.count, column: line.count) }; cell = []; quoted = true; inside = true }
      else if how.usesEscaping, c == back, i + 1 < bytes.count { i += 1; cell.append(Self.escape(bytes[i])) }
      else if c == comma { line.append((cell, quoted)); cell = []; quoted = false } else if c == 0x0A { endLine() } else if c == 0x0D { if i + 1 < bytes.count, bytes[i + 1] == 0x0A { i += 1 }; endLine() } else if !quoted || c != 0x20 { cell.append(c) }
      i += 1
    }
    if inside { throw CSVReadingError.misplacedQuote(row: lines.count, column: line.count) }; if !cell.isEmpty || quoted || !line.isEmpty { endLine() }
    guard let first = lines.first else { return }; var names = how.hasHeaderRow ? first.map { String(decoding: $0.bytes, as: UTF8.self) } : first.indices.map { "Column \($0)" }; if how.hasHeaderRow { lines.removeFirst() }
    var seen: [String: Int] = [:]; for k in names.indices { let old = seen[names[k], default: 0]; seen[names[k]] = old + 1; if old > 0 { names[k] += "_\(old)" } }
    if let range { guard range.lowerBound <= lines.count else { throw CSVReadingError.outOfBounds(requested: range.lowerBound, actual: lines.count) }; lines = Array(lines[range.clamped(to: 0..<lines.count)]) }
    for (row, one) in lines.enumerated() where one.count != names.count { throw CSVReadingError.wrongNumberOfColumns(row: row, columns: one.count, expected: names.count) }
    for name in wanted ?? names {
      guard let k = names.firstIndex(of: name) else { throw CSVReadingError.missingColumn(columnName: name) }
      let texts: [String?] = try lines.enumerated().map { row, one in guard let text = String(validating: one[k].bytes, as: UTF8.self) else { throw CSVReadingError.badEncoding(row: row, column: k, cellContents: Data(one[k].bytes)) }; return !one[k].quoted && how.nilEncodings.contains(text) ? nil : text }
      func fill<T>(_ type: CSVType, _ read: (String) -> T?) throws -> AnyColumn { AnyColumn(Column<T>(name: name, contents: try texts.enumerated().map { row, text in guard let text else { return nil }; guard let value = read(text) else { throw CSVReadingError.failedToParse(row: row, column: k, type: type, cellContents: Data(text.utf8)) }; return value })) }
      let some = texts.compactMap { $0 }, flag = { (text: String) -> Bool? in how.trueEncodings.contains(text) ? true : how.falseEncodings.contains(text) ? false : nil }, date = { (text: String) in how.dateParsers.lazy.compactMap { $0(text) }.first }, trim = { (text: String) in text.trimmingCharacters(in: .whitespaces) }
      let type = types[name] ?? (some.isEmpty ? .string : some.allSatisfy { Int(trim($0)) != nil } ? .integer : some.allSatisfy { Double(trim($0)) != nil } ? how.floatingPointType : some.allSatisfy { flag($0) != nil } ? .boolean : some.allSatisfy { date($0) != nil } ? .date : .string)
      switch type { case .integer: append(column: try fill(type) { Int(trim($0)) }); case .double: append(column: try fill(type) { Double(trim($0)) }); case .float: append(column: try fill(type) { Float(trim($0)) }); case .boolean: append(column: try fill(type, flag)); case .date: append(column: try fill(type, date)); case .string: append(column: try fill(type) { $0 }); case .data: append(column: try fill(type) { Data($0.utf8) }) }
    }
  }
  private static func escape(_ c: UInt8) -> UInt8 { switch c { case 0x6E: 0x0A; case 0x74: 0x09; case 0x72: 0x0D; default: c } }

  public init(contentsOfJSONFile url: URL, columns: [String]? = nil, types: [String: JSONType] = [:], options: JSONReadingOptions = .init()) throws { try self.init(jsonData: Data(contentsOf: url), columns: columns, types: types, options: options) }
  public init(jsonData data: Data, columns wanted: [String]? = nil, types: [String: JSONType] = [:], options how: JSONReadingOptions = .init()) throws {
    self.init(); guard let list = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { throw JSONReadingError.unsupportedStructure }
    let names = wanted ?? Array(Set(list.flatMap(\.keys))).sorted()
    for name in names {
      let values: [Any?] = list.map { $0[name].flatMap { $0 is NSNull ? nil : $0 } }, some = values.compactMap { $0 }, date = { (value: Any) in (value as? String).flatMap { text in how.dateParsers.lazy.compactMap { $0(text) }.first } }
      func isFlag(_ value: Any) -> Bool { (value as? NSNumber).map { String(cString: $0.objCType) == "c" } ?? (value is Bool) }
      func whole(_ value: Any) -> Int? { isFlag(value) ? nil : (value as? NSNumber).flatMap { Int(exactly: $0.doubleValue) } }
      func real(_ value: Any) -> Double? { isFlag(value) ? nil : (value as? NSNumber)?.doubleValue }
      func fill<T>(_ type: JSONType, _ read: @escaping (Any) -> T?) throws { append(column: Column<T>(name: name, contents: try values.enumerated().map { row, value in guard let value else { return nil }; guard let new = read(value) else { if let text = value as? String, type == .date { throw JSONReadingError.failedToParse(row: row, column: name, type: type, contents: text) }; throw JSONReadingError.wrongType(row: row, column: name, expectedType: type, value: value) }; return new })) }
      let type: JSONType; if let given = types[name] { type = given } else if some.allSatisfy(isFlag), !some.isEmpty { type = .boolean } else if some.allSatisfy({ whole($0) != nil }), !some.isEmpty { type = .integer } else if some.allSatisfy({ real($0) != nil }), !some.isEmpty { type = .double } else if some.allSatisfy({ $0 is String }) { type = !some.isEmpty && some.allSatisfy { date($0) != nil } ? .date : .string } else if some.allSatisfy({ $0 is [Any] }) { type = .array } else if some.allSatisfy({ $0 is [String: Any] }) { type = .object } else { throw JSONReadingError.incompatibleValues(column: name) }
      switch type { case .integer: try fill(type, whole); case .boolean: try fill(type) { (value: Any) -> Bool? in isFlag(value) ? (value as? NSNumber)?.boolValue ?? (value as? Bool) : nil }; case .double: try fill(type, real); case .date: try fill(type, date); case .string: try fill(type) { $0 as? String }; case .array: try fill(type) { (value: Any) -> [Any?]? in (value as? [Any])?.map { $0 is NSNull ? nil : $0 as Any? } }; case .object: try fill(type) { (value: Any) -> [String: Any?]? in (value as? [String: Any])?.mapValues { $0 is NSNull ? nil : $0 as Any? } } }
    }
  }
  public init(contentsOfSFrameDirectory url: URL, columns: [String]? = nil, rows: Range<Int>? = nil) throws { throw SFrameReadingError.unsupportedArchive(url.lastPathComponent) }
}
extension DataFrameProtocol {
  public func csvRepresentation(options how: CSVWritingOptions = .init()) throws -> Data {
    let quote = { (text: String) in text.contains(how.delimiter) || text.contains("\"") || text.contains { $0.isNewline } || text.isEmpty || text == how.nilEncoding ? "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\"" : text }, comma = String(how.delimiter)
    let text = { (value: Any?) -> String in switch value { case nil: how.nilEncoding; case let v as Bool: v ? how.trueEncoding : how.falseEncoding; case let v as Date: how.dateFormatter(v); case let v as Data: String(decoding: v, as: UTF8.self); case let v?: "\(v)" } }
    var lines = how.includesHeader ? [base.list.map { quote($0.name) }.joined(separator: comma)] : []; for row in picked { lines.append(base.list.map { column in column[row].map { quote(text($0)) } ?? how.nilEncoding }.joined(separator: comma)) }; return Data((lines.joined(separator: how.newline) + how.newline).utf8)
  }
  public func writeCSV(to url: URL, options: CSVWritingOptions = .init()) throws { try csvRepresentation(options: options).write(to: url) }
  public func jsonRepresentation(options how: JSONWritingOptions = .init()) throws -> Data {
    func plain(_ value: Any?) -> Any { switch value { case nil: NSNull(); case let v as Date: how.dateFormatter(v); case let v as Data: v.base64EncodedString(); case let v as [Any?]: v.map(plain); case let v as [String: Any?]: v.mapValues(plain); case let v as String: v; case let v as Bool: v; case let v as Int: v; case let v as Double: v; case let v as Float: Double(v); case let v?: "\(v)" } }
    let list = picked.map { row in Dictionary(base.list.filter { !$0.isNil(at: row) }.map { ($0.name, plain($0[row])) }, uniquingKeysWith: { a, _ in a }) }; var options: JSONSerialization.WritingOptions = []; if how.prettyPrint { options.insert(.prettyPrinted) }; if how.sortKeys { options.insert(.sortedKeys) }; return try JSONSerialization.data(withJSONObject: list, options: options)
  }
  public func writeJSON(to url: URL, options: JSONWritingOptions = .init()) throws { try jsonRepresentation(options: options).write(to: url) }
}
