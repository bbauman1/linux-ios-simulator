import Foundation

// NSPredicate(format:), NSSortDescriptor(key:ascending:) and NSExpression, which Linux Foundation has only in name.

// MARK: Reading values by name
/// An object that hands out its properties by name, as every Objective-C object does.
public protocol _KeyValueReadable: AnyObject { func value(forKey key: String) -> Any? }
/// An object that stands for something else in comparisons.
public protocol _PredicateComparable { var _predicateValue: AnyHashable { get } }

/// Many objects that answer as one
public protocol _KeyValueGroup: _KeyValueReadable { var _members: [Any] { get } }

/// Names for key paths. Swift knows the names of stored properties only, so each other path gets a number.
enum KeyPathNames {
  nonisolated(unsafe) private static var paths: [AnyKeyPath] = []
  private static let lock = NSLock()
  static func name(_ path: AnyKeyPath) -> String {
    let parts = "\(path)".split(separator: ".").dropFirst()
    if !"\(path)".contains("<"), !parts.isEmpty { return parts.map { $0.trimmingCharacters(in: ["?", "!"]) }.joined(separator: ".") }
    return lock.withLock {
      let i = paths.firstIndex(of: path) ?? { paths.append(path); return paths.count - 1 }()
      return "\u{1}\(i)"
    }
  }
  static func path(_ name: String) -> AnyKeyPath? { name.hasPrefix("\u{1}") ? lock.withLock { paths[Int(name.dropFirst())!] } : nil }
}
/// The outer value is nil if the object is of another type.
private func _read(_ object: Any, _ path: AnyKeyPath) -> Any? { object[keyPath: path] }

enum KeyValue {
  static func unwrap(_ value: Any?) -> Any? {
    guard let value, !(value is NSNull) else { return nil }
    guard let optional = value as? any OptionalValue else { return value }
    return unwrap(optional.content)
  }
  static func items(_ value: Any?) -> [Any]? {
    switch value {
    case let value as NSOrderedSet: value.array
    case let value as NSSet: value.allObjects
    case let value as NSArray: value.map { $0 }
    case let value as [Any]: value
    case is String, is NSString, is NSDictionary, is Data, is NSData, is [String: Any]: nil
    case let value as any Collection: Array(anything: value)
    default: nil
    }
  }
  static func value(_ object: Any?, _ key: String) -> Any? {
    guard let object = unwrap(object) else { return nil }
    if let path = KeyPathNames.path(key) {
      if let one = _read(object, path) { return unwrap(one) }
      if let many = items((object as? any _KeyValueGroup)?._members ?? object) { return many.compactMap { unwrap(_read($0, path)) } }
      return nil
    }
    if key.lowercased() == "self" { return object }
    if let object = object as? any _KeyValueReadable { return unwrap(object.value(forKey: key)) }
    if let object = object as? [String: Any] { return unwrap(object[key]) }
    if let object = object as? NSDictionary { return unwrap(object[key]) }
    if let items = items(object) { return items.map { value($0, key) ?? NSNull() } }
    if key == "length", let text = object as? String { return text.utf16.count }
    if key == "description" { return String(describing: object) }
    var mirror: Mirror? = Mirror(reflecting: object)
    while let here = mirror {
      if let child = here.children.first(where: { $0.label == key || $0.label == "_" + key }) { return unwrap(child.value) }
      mirror = here.superclassMirror
    }
    return nil
  }
  static func value(_ object: Any?, path: [String]) -> Any? {
    guard let key = path.first else { return unwrap(object) }
    guard key.hasPrefix("@") else { return value(value(object, key), path: Array(path.dropFirst())) }
    let items = items(unwrap(object)) ?? []
    if key == "@count" { return items.count }
    let values = items.compactMap { value($0, path: Array(path.dropFirst())) }, numbers = values.compactMap(Operand.number)
    switch key {
    case "@sum": return numbers.reduce(0, +)
    case "@avg": return numbers.isEmpty ? nil : numbers.reduce(0, +) / Double(numbers.count)
    case "@min": return values.min { Operand.order($0, $1) == .orderedAscending }
    case "@max": return values.max { Operand.order($0, $1) == .orderedAscending }
    case "@distinctUnionOfObjects": return values.reduce(into: [Any]()) { list, item in if !list.contains(where: { Operand.equal($0, item) }) { list.append(item) } }
    case "@unionOfObjects": return values
    default: return nil
    }
  }
}
protocol OptionalValue { var content: Any? { get } }
extension Optional: OptionalValue { var content: Any? { self } }
extension Array where Element == Any { init(anything collection: some Collection) { self = collection.map { $0 as Any } } }
/// For questions to something that is only known as AnyObject, which the rewriter sends here.
public func _simItem(_ object: AnyObject, _ key: String) -> Any? { (object as? NSDictionary)?.object(forKey: key) }
public func _simItem<Value>(_ dictionary: [String: Value], _ key: String) -> Value? { dictionary[key] }
public func _simItem<Value>(_ dictionary: [AnyHashable: Value], _ key: String) -> Value? { dictionary[key] }
public func _simEqual(_ a: Any, _ b: Any?) -> Bool { (a as? NSObject)?.isEqual(b.map { $0 as AnyObject }) ?? false }
extension NSObject {
  /// Objective-C's classes answer what their objects do.
  @_disfavoredOverload public class func classForCoder() -> AnyClass { self }
  /// Properties by name, for the classes that have them that way: managed objects, dictionaries, and stored properties of Swift classes.
  @_disfavoredOverload public func value(forKeyPath path: String) -> Any? { KeyValue.value(self, path: path.split(separator: ".").map(String.init)) }
}

enum Operand {
  static func number(_ value: Any?) -> Double? {
    switch value {
    case let value as Bool: value ? 1 : 0
    case let value as NSNumber: value.doubleValue
    case let value as any BinaryInteger: Double(value)
    case let value as Double: value
    case let value as Float: Double(value)
    case let value as Decimal: NSDecimalNumber(decimal: value).doubleValue
    default: nil
    }
  }
  /// Whole numbers beyond 2^53 are not exact as Double.
  static func integer(_ value: Any?) -> Int64? {
    switch value {
    case let value as Bool: value ? 1 : 0
    case let value as any BinaryInteger: Int64(exactly: value)
    case let value as NSNumber: value.doubleValue == value.doubleValue.rounded() && abs(value.doubleValue) < 9e18 ? value.int64Value : nil
    default: nil
    }
  }
  static func text(_ value: Any?) -> String? { value as? String ?? (value as? NSString).map { $0 as String } ?? (value as? NSAttributedString)?.string }
  static func date(_ value: Any?) -> Date? { value as? Date ?? (value as? NSDate).map { $0 as Date } }
  static func equal(_ a: Any?, _ b: Any?) -> Bool {
    let a = KeyValue.unwrap(a), b = KeyValue.unwrap(b)
    guard let a, let b else { return a == nil && b == nil }
    if let a = a as? any _PredicateComparable, let b = b as? any _PredicateComparable { return a._predicateValue == b._predicateValue }
    if let a = text(a), let b = text(b) { return a == b }
    if let a = integer(a), let b = integer(b) { return a == b }
    if let a = number(a), let b = number(b) { return a == b }
    if let a = date(a), let b = date(b) { return a == b }
    if let a = KeyValue.items(a), let b = KeyValue.items(b) { return a.count == b.count && zip(a, b).allSatisfy { equal($0, $1) } }
    if let a = a as? NSObject, let b = b as? NSObject { return a.isEqual(b) }
    if let a = a as? AnyHashable, let b = b as? AnyHashable { return a == b }
    return type(of: a) is AnyClass && type(of: b) is AnyClass && (a as AnyObject) === (b as AnyObject)
  }
  static func order(_ a: Any?, _ b: Any?) -> ComparisonResult? {
    let a = KeyValue.unwrap(a), b = KeyValue.unwrap(b)
    if let a = text(a), let b = text(b) { return a == b ? .orderedSame : a < b ? .orderedAscending : .orderedDescending }
    if let a = integer(a), let b = integer(b) { return a == b ? .orderedSame : a < b ? .orderedAscending : .orderedDescending }
    if let a = number(a), let b = number(b) { return a == b ? .orderedSame : a < b ? .orderedAscending : .orderedDescending }
    if let a = date(a), let b = date(b) { return a.compare(b) }
    return nil
  }
  /// Nothing comes before something, as in Core Data and in sorted arrays.
  static func sortOrder(_ a: Any?, _ b: Any?) -> ComparisonResult {
    switch (KeyValue.unwrap(a) == nil, KeyValue.unwrap(b) == nil) {
    case (true, true): .orderedSame
    case (true, false): .orderedAscending
    case (false, true): .orderedDescending
    default: order(a, b) ?? .orderedSame
    }
  }
}

// MARK: Expressions
/// Foundation's NSExpression has no initializers on Linux. FoundationShadow.swift puts this one in its place.
/// Objects whose methods an expression can call with FUNCTION(object, "name:", …)
public protocol _AnswersExpressions { func _answer(_ name: String, _ values: [Any?]) -> Any? }

open class NSExpression: NSObject, @unchecked Sendable {
  public typealias ExpressionType = Foundation.NSExpression.ExpressionType
  indirect enum Node {
    case constant(Any?), object, variable(String), path(NSExpression, [String]), function(String, [NSExpression]), list([NSExpression]), subquery(NSExpression, String, NSPredicate), block((Any?, [NSExpression], NSMutableDictionary?) -> Any, [NSExpression])
  }
  let node: Node
  init(_ node: Node) { self.node = node }
  public init(forConstantValue value: Any?) { node = .constant(KeyValue.unwrap(value)) }
  public init(forKeyPath path: String) { node = .path(NSExpression(.object), path.split(separator: ".").map(String.init)) }
  /// The property's name when Swift tells it, which it does for stored properties. Others are read through the key path itself.
  public init<Root, Value>(forKeyPath path: KeyPath<Root, Value>) { node = .path(NSExpression(.object), [KeyPathNames.name(path)]) }
  public init(forVariable name: String) { node = .variable(name) }
  public init(forFunction name: String, arguments: [Any]) { node = .function(name, arguments.map { $0 as? NSExpression ?? NSExpression(forConstantValue: $0) }) }
  public init(forAggregate items: [Any]) { node = .list(items.map { $0 as? NSExpression ?? NSExpression(forConstantValue: $0) }) }
  public init(forConditional predicate: Foundation.NSPredicate, trueExpression yes: NSExpression, falseExpression no: NSExpression) {
    node = .block({ object, _, _ in (predicate.evaluate(with: object) ? yes : no).expressionValue(with: object, context: nil) as Any }, [])
  }
  public init(block: @escaping (Any?, [NSExpression], NSMutableDictionary?) -> Any, arguments: [NSExpression]?) { node = .block(block, arguments ?? []) }
  public convenience init(format: String, _ arguments: Any?...) { self.init(format: format, argumentArray: arguments.map { $0 as Any }) }
  public convenience init(format: String, argumentArray: [Any]) { var parser = PredicateParser(format, argumentArray); let read = parser.expression(); parser.end(); self.init(read.node) }
  open class func expressionForEvaluatedObject() -> NSExpression { NSExpression(.object) }

  open var expressionType: ExpressionType {
    switch node {
    case .constant: .constantValue; case .object: .evaluatedObject; case .variable: .variable; case .path: .keyPath; case .function: .function; case .list: .aggregate; case .subquery: .subquery; case .block: .block
    }
  }
  open var keyPath: String { if case .path(_, let path) = node { path.joined(separator: ".") } else { "" } }
  open var constantValue: Any! { if case .constant(let value) = node { value } else { nil } }
  open var function: String { if case .function(let name, _) = node { name } else { "" } }
  open var arguments: [NSExpression]? { switch node { case .function(_, let list), .block(_, let list): list; default: nil } }
  open var collection: Any { if case .list(let items) = node { items } else { [NSExpression]() } }
  open func expressionValue(with object: Any?, context: NSMutableDictionary?) -> Any? { value(object, context as? [String: Any] ?? [:]) }

  func value(_ object: Any?, _ variables: [String: Any]) -> Any? {
    switch node {
    case .constant(let value): return value
    case .object: return KeyValue.unwrap(object)
    case .variable(let name): return KeyValue.unwrap(variables[name])
    case .path(let base, let path): return KeyValue.value(base.value(object, variables), path: path)
    case .list(let items): return items.map { $0.value(object, variables) ?? NSNull() }
    case .subquery(let list, let name, let predicate): return (KeyValue.items(list.value(object, variables)) ?? []).filter { item in var inner = variables; inner[name] = item; return predicate.evaluate(with: item, substitutionVariables: inner) }
    case .block(let work, let arguments): return KeyValue.unwrap(work(object, arguments, nil))
    case .function(let name, let arguments):
      if let target = arguments.first?.value(object, variables) as? any _AnswersExpressions { return target._answer(name, arguments.dropFirst().map { $0.value(object, variables) }) }
      return call(name.hasSuffix(":") ? String(name.dropLast()) : name, arguments.map { $0.value(object, variables) })
    }
  }
  private func call(_ name: String, _ values: [Any?]) -> Any? {
    let list = values.count == 1 ? KeyValue.items(values[0]) : nil, all: [Any] = list ?? values.compactMap { $0 }, numbers = all.compactMap(Operand.number)
    func two(_ work: (Double, Double) -> Double) -> Any? {
      guard values.count == 2, let a = Operand.number(values[0]), let b = Operand.number(values[1]) else { return nil }
      let result = work(a, b)
      if Operand.integer(values[0]) != nil, Operand.integer(values[1]) != nil, let whole = Int(exactly: result.rounded(.towardZero)), values.allSatisfy({ !($0 is Double) && !($0 is Float) }) { return whole }
      return result
    }
    func bits(_ work: (Int, Int) -> Int) -> Any? {
      guard values.count == 2, let a = Operand.integer(values[0]), let b = Operand.integer(values[1]) else { return nil }
      return work(Int(a), Int(b))
    }
    switch name {
    case "count": return list?.count ?? (values.first.flatMap { $0 } == nil ? 0 : 1)
    case "sum": return numbers.reduce(0, +)
    case "average": return numbers.isEmpty ? nil : numbers.reduce(0, +) / Double(numbers.count)
    case "min": return all.min { Operand.order($0, $1) == .orderedAscending }
    case "max": return all.max { Operand.order($0, $1) == .orderedAscending }
    case "add:to", "add": return two(+)
    case "from:subtract", "subtract": return two(-)
    case "multiply:by", "multiply": return two(*)
    case "divide:by", "divide": return two(/)
    case "bitwiseAnd:with": return bits(&); case "bitwiseOr:with": return bits(|); case "bitwiseXor:with": return bits(^)
    case "leftshift:by": return bits { $0 << $1 }; case "rightshift:by": return bits { $0 >> $1 }
    case "onesComplement": return Operand.integer(values.first ?? nil).map { ~Int($0) }
    case "modulus:by", "modulus": return two { fmod($0, $1) }
    case "raise:toPower", "raise": return two { pow($0, $1) }
    case "sqrt": return numbers.first.map(sqrt); case "ln": return numbers.first.map { log($0) }; case "log": return numbers.first.map(log10); case "exp": return numbers.first.map { exp($0) }
    case "abs": return numbers.first.map(abs); case "ceiling": return numbers.first.map { ceil($0) }; case "floor": return numbers.first.map { floor($0) }; case "trunc": return numbers.first.map { trunc($0) }
    case "uppercase": return Operand.text(all.first)?.uppercased(); case "lowercase": return Operand.text(all.first)?.lowercased(); case "length": return Operand.text(all.first)?.utf16.count
    case "now": return Date()
    case "CAST":
      switch Operand.text(values.last ?? nil) {
      case "NSDate"?: return numbers.first.map { Date(timeIntervalSinceReferenceDate: $0) }
      case "NSNumber"?: return Operand.date(values[0])?.timeIntervalSinceReferenceDate ?? Operand.number(values[0]) ?? Operand.text(values[0]).flatMap { Double($0) }
      case "NSString"?: return values[0].map { "\($0)" }
      default: return values.first ?? nil
      }
    default: fatalError("NSExpression does not know the function \(name).")
    }
  }
  open override var description: String {
    func written(_ value: Any?) -> String {
      switch KeyValue.unwrap(value) {
      case nil: "nil"
      case let value? where Operand.text(value) != nil: "\"" + Operand.text(value)!.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
      case let value as Bool: value ? "1" : "0"
      case let value as Date: "CAST(\(value.timeIntervalSinceReferenceDate), \"NSDate\")"
      case let value?: KeyValue.items(value).map { "{" + $0.map(written).joined(separator: ", ") + "}" } ?? "\(value)"
      }
    }
    switch node {
    case .constant(let value): return written(value)
    case .object: return "SELF"
    case .variable(let name): return "$" + name
    case .path(let base, let path): if case .object = base.node { return path.joined(separator: ".") }; return base.description + "." + path.joined(separator: ".")
    case .list(let items): return "{" + items.map(\.description).joined(separator: ", ") + "}"
    case .subquery(let list, let name, let predicate): return "SUBQUERY(\(list), $\(name), \(predicate._format))"
    case .block: return "BLOCK"
    case .function(let name, let arguments):
      let signs = ["add:to:": "+", "from:subtract:": "-", "multiply:by:": "*", "divide:by:": "/", "raise:toPower:": "**", "bitwiseAnd:with:": "&", "bitwiseOr:with:": "|", "bitwiseXor:with:": "^", "leftshift:by:": "<<", "rightshift:by:": ">>"]
      if let sign = signs[name] { return "\(arguments[0]) \(sign) \(arguments[1])" }
      return "\(name.hasSuffix(":") ? String(name.dropLast()) : name)(\(arguments.map(\.description).joined(separator: ", ")))"
    }
  }
}

// MARK: Comparisons
/// Takes the place of Foundation's class of the same name, like NSExpression.
open class NSComparisonPredicate: NSPredicate, @unchecked Sendable {
  public typealias Options = Foundation.NSComparisonPredicate.Options
  public typealias Modifier = Foundation.NSComparisonPredicate.Modifier
  public typealias Operator = Foundation.NSComparisonPredicate.Operator
  public let leftExpression: NSExpression, rightExpression: NSExpression, comparisonPredicateModifier: Modifier, predicateOperatorType: Operator, options: Options
  public init(leftExpression: NSExpression, rightExpression: NSExpression, modifier: Modifier, type: Operator, options: Options = []) {
    self.leftExpression = leftExpression; self.rightExpression = rightExpression; comparisonPredicateModifier = modifier; predicateOperatorType = type; self.options = options
    super.init { object, variables in Self.test(leftExpression.value(object, variables ?? [:]), rightExpression.value(object, variables ?? [:]), modifier, type, options) }
  }
  open override func copy(with zone: NSZone? = nil) -> Any { self }
  open override func isEqual(_ object: Any?) -> Bool { (object as? NSComparisonPredicate)?._format == _format }
  open override var hash: Int { _format.hashValue }

  private static func test(_ left: Any?, _ right: Any?, _ modifier: Modifier, _ type: Operator, _ options: Options) -> Bool {
    switch modifier {
    case .direct: compare(left, right, type, options)
    case .any: (KeyValue.items(left) ?? []).contains { compare($0, right, type, options) }
    case .all: (KeyValue.items(left) ?? []).allSatisfy { compare($0, right, type, options) }
    @unknown default: false
    }
  }
  private static func folded(_ text: String, _ options: Options) -> String {
    var how: String.CompareOptions = []
    if options.contains(.caseInsensitive) { how.insert(.caseInsensitive) }
    if options.contains(.diacriticInsensitive) { how.insert(.diacriticInsensitive) }
    return how.isEmpty ? text : text.folding(options: how, locale: nil)
  }
  private static func compare(_ left: Any?, _ right: Any?, _ type: Operator, _ options: Options) -> Bool {
    var left = left, right = right
    let list = type == .in ? right : left
    if let text = Operand.text(left) { left = folded(text, options) }
    if let text = Operand.text(right) , type != .matches { right = folded(text, options) }
    switch type {
    case .equalTo: return Operand.equal(left, right)
    case .notEqualTo: return !Operand.equal(left, right)
    case .lessThan: return Operand.order(left, right) == .orderedAscending
    case .greaterThan: return Operand.order(left, right) == .orderedDescending
    case .lessThanOrEqualTo: return Operand.order(left, right).map { $0 != .orderedDescending } ?? false
    case .greaterThanOrEqualTo: return Operand.order(left, right).map { $0 != .orderedAscending } ?? false
    case .in, .contains:
      let item = type == .in ? left : right
      if let items = KeyValue.items(list) { return items.contains { other in Operand.equal(Operand.text(other).map { folded($0, options) } ?? other, item) } }
      guard let all = Operand.text(type == .in ? right : left), let part = Operand.text(item) else { return false }
      return part.isEmpty || all.contains(part)
    case .beginsWith: return Operand.text(left).flatMap { text in Operand.text(right).map { text.hasPrefix($0) } } ?? false
    case .endsWith: return Operand.text(left).flatMap { text in Operand.text(right).map { text.hasSuffix($0) } } ?? false
    case .like, .matches:
      guard let text = Operand.text(left), var pattern = Operand.text(right) else { return false }
      if type == .like { pattern = pattern.map { $0 == "*" ? ".*" : $0 == "?" ? "." : NSRegularExpression.escapedPattern(for: String($0)) }.joined() }
      let how: NSRegularExpression.Options = options.contains(.caseInsensitive) ? [.caseInsensitive, .dotMatchesLineSeparators] : type == .like ? [.dotMatchesLineSeparators] : []
      guard let expression = try? NSRegularExpression(pattern: "^(?:\(pattern))$", options: how) else { fatalError("NSPredicate cannot read the pattern \(pattern).") }
      return expression.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    case .between:
      guard let items = KeyValue.items(right), items.count == 2 else { return false }
      return compare(left, items[0], .greaterThanOrEqualTo, options) && compare(left, items[1], .lessThanOrEqualTo, options)
    default: return false
    }
  }
  open override var predicateFormat: String {
    let words: [Operator: String] = [.equalTo: "==", .notEqualTo: "!=", .lessThan: "<", .lessThanOrEqualTo: "<=", .greaterThan: ">", .greaterThanOrEqualTo: ">=", .in: "IN", .contains: "CONTAINS", .beginsWith: "BEGINSWITH", .endsWith: "ENDSWITH", .like: "LIKE", .matches: "MATCHES", .between: "BETWEEN"]
    let marks = (options.contains(.caseInsensitive) ? "c" : "") + (options.contains(.diacriticInsensitive) ? "d" : "")
    return (comparisonPredicateModifier == .any ? "ANY " : comparisonPredicateModifier == .all ? "ALL " : "") + "\(leftExpression) \(words[predicateOperatorType] ?? "?")\(marks.isEmpty ? "" : "[\(marks)]") \(rightExpression)"
  }
}

// MARK: Predicates
/// What the parser makes for one half of an AND. Foundation's compound predicate has no text on Linux.
extension NSPredicate {
  nonisolated(unsafe) private static let key = UnsafeRawPointer(UnsafeMutablePointer<UInt8>.allocate(capacity: 1))
  /// The comparisons inside, if this came from a format string.
  public var _parsed: NSPredicate { objc_getAssociatedObject(self, Self.key) as? NSPredicate ?? self }
  /// predicateFormat of a predicate that came from a format string. Foundation's own property stops the program for other kinds.
  public var _format: String {
    switch _parsed {
    case let predicate as NSComparisonPredicate: return predicate.predicateFormat
    case let predicate as NSCompoundPredicate:
      let parts = predicate.subpredicates.map { part in let text = part._format; return (part._parsed as? NSCompoundPredicate).map { $0.compoundPredicateType != .not && $0.subpredicates.count > 1 } == true ? "(\(text))" : text }
      switch predicate.compoundPredicateType {
      case .not: return "NOT " + (parts.first ?? "")
      case .and: return parts.isEmpty ? "TRUEPREDICATE" : parts.joined(separator: " AND ")
      case .or: return parts.isEmpty ? "FALSEPREDICATE" : parts.joined(separator: " OR ")
      @unknown default: return ""
      }
    case let predicate: return predicate.isEqual(NSPredicate(value: true)) ? "TRUEPREDICATE" : predicate.isEqual(NSPredicate(value: false)) ? "FALSEPREDICATE" : "BLOCKPREDICATE"
    }
  }
  /// Arguments can be anything that %@ and the like can stand for on Apple's systems, Swift strings and dates included.
  public convenience init(format: String, _ arguments: Any?...) { self.init(format: format, argumentArray: arguments.map { $0 ?? NSNull() }) }
  public convenience init(format: String, argumentArray: [Any]?) {
    var parser = PredicateParser(format, argumentArray ?? []); let parsed = parser.predicate(); parser.end()
    self.init { object, variables in parsed.evaluate(with: object, substitutionVariables: variables) }
    objc_setAssociatedObject(self, Self.key, parsed, .OBJC_ASSOCIATION_RETAIN)
  }
  public func withSubstitutionVariables(_ variables: [String: Any]) -> NSPredicate { NSPredicate { object, _ in self.evaluate(with: object, substitutionVariables: variables) } }
}

struct PredicateParser {
  private enum Token: Equatable { case word(String), text(String), number(String), sign(String), argument(Character), variable(String), end }
  private let format: String
  private var tokens: [Token] = [], position = 0, arguments: [Any], next = 0

  init(_ format: String, _ arguments: [Any]) { self.format = format; self.arguments = arguments; read(Array(format)) }
  private func fail(_ why: String) -> Never { fatalError("Unable to parse the format string \"\(format)\": \(why)") }

  private mutating func read(_ text: [Character]) {
    var i = 0
    func isName(_ c: Character) -> Bool { c.isLetter || c.isNumber || c == "_" }
    while i < text.count {
      let c = text[i]
      if c.isWhitespace { i += 1; continue }
      if c == "\"" || c == "'" {
        var value = ""; i += 1
        while i < text.count, text[i] != c { if text[i] == "\\", i + 1 < text.count { i += 1; value.append(text[i] == "n" ? "\n" : text[i] == "t" ? "\t" : text[i]) } else { value.append(text[i]) }; i += 1 }
        guard i < text.count else { fail("a quotation mark is missing") }
        tokens.append(.text(value)); i += 1; continue
      }
      if c == "%" {
        i += 1; while i < text.count, "lhqzt".contains(text[i]) { i += 1 }
        guard i < text.count else { fail("% stands at the end") }
        if text[i] == "%" { tokens.append(.sign("%")) } else { tokens.append(.argument(text[i])) }
        i += 1; continue
      }
      if c == "$" { var name = ""; i += 1; while i < text.count, isName(text[i]) { name.append(text[i]); i += 1 }; tokens.append(.variable(name)); continue }
      if c.isNumber || (c == "." && i + 1 < text.count && text[i + 1].isNumber) {
        var value = ""
        while i < text.count, text[i].isNumber || text[i] == "." || text[i] == "x" || (value.hasPrefix("0x") && text[i].isHexDigit) || ("eE".contains(text[i])) || ("+-".contains(text[i]) && "eE".contains(value.last!)) { value.append(text[i]); i += 1 }
        tokens.append(.number(value)); continue
      }
      if c.isLetter || c == "_" || c == "@" || c == "#" {
        var name = c == "#" ? "" : "\(c)"; i += 1
        while i < text.count, isName(text[i]) { name.append(text[i]); i += 1 }
        // Functions carry the colons of their method: uppercase:(name), add:to:(1, 2)
        var end = i, more = ""
        while end < text.count, isName(text[end]) || text[end] == ":" { more.append(text[end]); end += 1 }
        if more.hasSuffix(":"), end < text.count, text[end] == "(" { name += more; i = end }
        tokens.append(.word(name)); continue
      }
      let pair = i + 1 < text.count ? String([c, text[i + 1]]) : ""
      if ["==", "!=", "<>", "<=", ">=", "=<", "=>", "&&", "||", "**", ":=", "<<", ">>"].contains(pair) { tokens.append(.sign(pair)); i += 2; continue }
      tokens.append(.sign(String(c))); i += 1
    }
    tokens.append(.end)
  }

  private var here: Token { tokens[position] }
  private func isWord(_ words: String..., at offset: Int = 0) -> Bool { if position + offset < tokens.count, case .word(let word) = tokens[position + offset] { words.contains(word.uppercased()) } else { false } }
  private mutating func take(sign: String) -> Bool { if here == .sign(sign) { position += 1; return true }; return false }
  private mutating func need(_ sign: String) { if !take(sign: sign) { fail("\(sign) is missing") } }
  private mutating func argument() -> Any { guard next < arguments.count else { fail("there are too few arguments") }; next += 1; return arguments[next - 1] }
  mutating func end() { if here != .end { fail("it goes on after its end") } }

  // OR binds the least, then AND, then NOT.
  mutating func predicate() -> NSPredicate {
    var parts = [conjunction()]
    while here == .sign("||") || isWord("OR") { position += 1; parts.append(conjunction()) }
    return parts.count == 1 ? parts[0] : NSCompoundPredicate(orPredicateWithSubpredicates: parts)
  }
  private mutating func conjunction() -> NSPredicate {
    var parts = [negation()]
    while here == .sign("&&") || isWord("AND") { position += 1; parts.append(negation()) }
    return parts.count == 1 ? parts[0] : NSCompoundPredicate(andPredicateWithSubpredicates: parts)
  }
  private mutating func negation() -> NSPredicate {
    if here == .sign("!") || isWord("NOT") { position += 1; return NSCompoundPredicate(notPredicateWithSubpredicate: negation()) }
    if isWord("TRUEPREDICATE") { position += 1; return NSPredicate(value: true) }
    if isWord("FALSEPREDICATE") { position += 1; return NSPredicate(value: false) }
    if here == .sign("("), holdsPredicate() { position += 1; let inner = predicate(); need(")"); return inner }
    return comparison()
  }
  /// Whether the bracket here is around a predicate, not around a part of an expression such as (a + b) > 2.
  private func holdsPredicate() -> Bool {
    var depth = 0
    for token in tokens[position...] {
      switch token {
      case .sign("("), .sign("{"): depth += 1
      case .sign(")"), .sign("}"): depth -= 1; if depth == 0 { return false }
      case .sign(let sign) where depth == 1 && ["==", "=", "!=", "<>", "<", ">", "<=", ">=", "=<", "=>", "&&", "||", "!"].contains(sign): return true
      case .word(let word) where depth == 1 && ["AND", "OR", "NOT", "IN", "CONTAINS", "BEGINSWITH", "ENDSWITH", "LIKE", "MATCHES", "BETWEEN", "TRUEPREDICATE", "FALSEPREDICATE", "ANY", "ALL", "SOME", "NONE"].contains(word.uppercased()): return true
      default: break
      }
      if case .sign("(") = token, depth > 1 { var copy = self; copy.position += 1; if copy.here == .sign("("), copy.holdsPredicate() { return true } }
    }
    return false
  }
  private mutating func comparison() -> NSPredicate {
    var modifier = NSComparisonPredicate.Modifier.direct, isNone = false
    if isWord("ANY", "SOME") { modifier = .any; position += 1 } else if isWord("ALL") { modifier = .all; position += 1 } else if isWord("NONE") { modifier = .any; isNone = true; position += 1 }
    let left = expression()
    let signs: [String: NSComparisonPredicate.Operator] = ["==": .equalTo, "=": .equalTo, "!=": .notEqualTo, "<>": .notEqualTo, "<": .lessThan, ">": .greaterThan, "<=": .lessThanOrEqualTo, "=<": .lessThanOrEqualTo, ">=": .greaterThanOrEqualTo, "=>": .greaterThanOrEqualTo]
    let words: [String: NSComparisonPredicate.Operator] = ["IN": .in, "CONTAINS": .contains, "BEGINSWITH": .beginsWith, "ENDSWITH": .endsWith, "LIKE": .like, "MATCHES": .matches, "BETWEEN": .between]
    var type: NSComparisonPredicate.Operator, options: NSComparisonPredicate.Options = []
    switch here {
    case .sign(let sign) where signs[sign] != nil: type = signs[sign]!
    case .word(let word) where words[word.uppercased()] != nil: type = words[word.uppercased()]!
    default: fail("a comparison is missing after \(left)")
    }
    position += 1
    if take(sign: "[") {
      while !take(sign: "]") {
        guard case .word(let marks) = here else { fail("] is missing") }
        if marks.contains("c") { options.insert(.caseInsensitive) }; if marks.contains("d") { options.insert(.diacriticInsensitive) }; if marks.contains("n") { options.insert(.normalized) }
        position += 1
      }
    }
    let result = NSComparisonPredicate(leftExpression: left, rightExpression: expression(), modifier: modifier, type: type, options: options)
    return isNone ? NSCompoundPredicate(notPredicateWithSubpredicate: result) : result
  }

  /// Signs for single bits bind less than sums, and | the least, as in C. Sets of options are tested with them: (mediaSubtypes & 8) != 0
  mutating func expression() -> NSExpression { binary(0) }
  private static let bitSigns: [[(String, String)]] = [[("|", "bitwiseOr:with:")], [("^", "bitwiseXor:with:")], [("&", "bitwiseAnd:with:")], [("<<", "leftshift:by:"), (">>", "rightshift:by:")]]
  private mutating func binary(_ level: Int) -> NSExpression {
    guard level < Self.bitSigns.count else { return sum() }
    var left = binary(level + 1)
    while let (_, name) = Self.bitSigns[level].first(where: { here == .sign($0.0) }) { position += 1; left = NSExpression(.function(name, [left, binary(level + 1)])) }
    return left
  }
  private mutating func sum() -> NSExpression {
    var left = product()
    while true {
      if take(sign: "+") { left = NSExpression(.function("add:to:", [left, product()])) } else if take(sign: "-") { left = NSExpression(.function("from:subtract:", [left, product()])) } else { return left }
    }
  }
  private mutating func product() -> NSExpression {
    var left = power()
    while true {
      if take(sign: "*") { left = NSExpression(.function("multiply:by:", [left, power()])) } else if take(sign: "/") { left = NSExpression(.function("divide:by:", [left, power()])) } else { return left }
    }
  }
  private mutating func power() -> NSExpression { let base = path(); return take(sign: "**") ? NSExpression(.function("raise:toPower:", [base, power()])) : base }
  private mutating func path() -> NSExpression {
    var base = primary()
    while true {
      if take(sign: ".") {
        let key: String
        switch here { case .word(let word): key = word; case .argument("K"): position += 1; base = join(base, "\(argument())"); continue; default: fail("a name is missing after a dot") }
        position += 1; base = join(base, key)
      } else if take(sign: "[") {
        // items[2], items[FIRST], items[SIZE]
        let index = isWord("FIRST", "LAST", "SIZE") ? { () -> NSExpression in defer { position += 1 }; if case .word(let word) = here { return NSExpression(forConstantValue: word.uppercased()) }; return NSExpression(forConstantValue: nil) }() : expression()
        need("]"); let list = base
        base = NSExpression(.block({ object, parts, _ in
          let items = KeyValue.items(parts[0].value(object, [:])) ?? []
          switch parts[1].value(object, [:]) {
          case "SIZE" as String: return items.count
          case "FIRST" as String: return items.first ?? NSNull()
          case "LAST" as String: return items.last ?? NSNull()
          case let index: guard let index = Operand.integer(index), items.indices.contains(Int(index)) else { return NSNull() }; return items[Int(index)]
          }
        }, [list, index]))
      } else { return base }
    }
  }
  private func join(_ base: NSExpression, _ keys: String) -> NSExpression {
    let keys = keys.split(separator: ".").map(String.init)
    if case .path(let first, let path) = base.node { return NSExpression(.path(first, path + keys)) }
    return NSExpression(.path(base, keys))
  }
  private mutating func primary() -> NSExpression {
    let token = here; position += 1
    switch token {
    case .text(let text): return NSExpression(forConstantValue: text)
    case .number(let text):
      if text.hasPrefix("0x"), let value = Int(text.dropFirst(2), radix: 16) { return NSExpression(forConstantValue: value) }
      if let value = Int(text) { return NSExpression(forConstantValue: value) }
      guard let value = Double(text) else { fail("\(text) is not a number") }
      return NSExpression(forConstantValue: value)
    case .variable(let name): return NSExpression(forVariable: name)
    case .argument("K"): return NSExpression(forKeyPath: "\(argument())")
    case .argument: let value = argument(); return value as? NSExpression ?? NSExpression(forConstantValue: value)
    case .sign("-"):
      let value = primary()
      if case .constant(let number) = value.node { if let whole = number as? Int { return NSExpression(forConstantValue: -whole) }; if let real = number as? Double { return NSExpression(forConstantValue: -real) } }
      return NSExpression(.function("from:subtract:", [NSExpression(forConstantValue: 0), value]))
    case .sign("~"): return NSExpression(.function("onesComplement:", [primary()]))
    case .sign("("): let inner = expression(); need(")"); return inner
    case .sign("{"):
      var items: [NSExpression] = []
      if !take(sign: "}") { repeat { items.append(expression()) } while take(sign: ","); need("}") }
      return NSExpression(.list(items))
    case .word(let word):
      if here == .sign("(") {
        position += 1
        if word.uppercased() == "SUBQUERY" {
          let list = expression(); need(","); guard case .variable(let name) = here else { fail("SUBQUERY needs a variable") }; position += 1; need(",")
          let inner = predicate(); need(")"); return NSExpression(.subquery(list, name, inner))
        }
        var items: [NSExpression] = []
        if !take(sign: ")") { repeat { items.append(expression()) } while take(sign: ","); need(")") }
        if word.uppercased() == "FUNCTION", items.count >= 2, case .constant(let name as String) = items[1].node { return NSExpression(.function(name, [items[0]] + items.dropFirst(2))) }
        return NSExpression(.function(word, items))
      }
      switch word.uppercased() {
      case "SELF": return NSExpression(.object)
      case "NIL", "NULL": return NSExpression(forConstantValue: nil)
      case "TRUE", "YES": return NSExpression(forConstantValue: true)
      case "FALSE", "NO": return NSExpression(forConstantValue: false)
      default: return NSExpression(forKeyPath: word)
      }
    default: fail("a value is missing")
    }
  }
}

// MARK: Sorting by name
extension NSSortDescriptor {
  /// For values that are not Comparable, such as optional ones and Objective-C's own. Nil comes first.
  @_disfavoredOverload public convenience init<Root, Value>(keyPath: KeyPath<Root, Value>, ascending: Bool) {
    self.init(keyPath: keyPath, ascending: ascending, comparator: { Operand.sortOrder(KeyValue.unwrap($0), KeyValue.unwrap($1)) })
  }
  nonisolated(unsafe) private static let nameKey = UnsafeRawPointer(UnsafeMutablePointer<UInt8>.allocate(capacity: 1))
  private struct Box { let value: Any }
  /// The name of the property. Only for descriptors that were made with one.
  public var key: String? { objc_getAssociatedObject(self, Self.nameKey) as? String }
  public convenience init(key: String?, ascending: Bool, comparator: Comparator? = nil) {
    self.init(keyPath: whole(Any.self), ascending: ascending, comparator: Self._comparator(key: key, comparator)); _name(key)
  }
  /// The values are compared as the typed descriptor does, direction included.
  public convenience init<Compared>(_ sortDescriptor: SortDescriptor<Compared>) {
    self.init(keyPath: whole(Any.self), ascending: true) { a, b in
      guard let a = a as? Compared, let b = b as? Compared else { return .orderedSame }
      return sortDescriptor.compare(a, b)
    }
  }
  /// For subclasses in other modules, which can't call the initializer above.
  public static func _comparator(key: String?, _ comparator: Comparator? = nil) -> Comparator {
    let path = key?.split(separator: ".").map(String.init) ?? []
    return { a, b in
      let a = KeyValue.value(a, path: path), b = KeyValue.value(b, path: path)
      return comparator?(a ?? NSNull(), b ?? NSNull()) ?? Operand.sortOrder(a, b)
    }
  }
  public func _name(_ key: String?) { objc_setAssociatedObject(self, Self.nameKey, key, .OBJC_ASSOCIATION_RETAIN) }
  public func _order(_ a: Any, _ b: Any) -> ComparisonResult { compare(a, to: b) }
}
/// A key path to the object itself. The one for `Any` takes every object.
private func whole<T>(_ type: T.Type) -> KeyPath<T, T> { \T.self }

// On Apple's systems every object can stand for %@. The object is kept, because nobody knows when the formatting is over.
private func encoded(_ object: AnyObject) -> [Int] { [Int(bitPattern: Unmanaged.passRetained(object).toOpaque())] }
extension Date: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { encoded(self as NSDate) } }
extension UUID: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { encoded(uuidString as NSString) } }
extension URL: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { encoded(absoluteString as NSString) } }
extension Array: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { encoded("\(self)" as NSString) } }
extension Dictionary: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { encoded("\(self)" as NSString) } }
extension Set: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { encoded("\(self)" as NSString) } }
extension NSObject: @retroactive CVarArg {
  public var _cVarArgEncoding: [Int] { encoded(self is NSArray || self is NSSet ? "\(self)" as NSString : self) }
}
extension NSPredicate {
  /// `NSPredicate()`: everything fits. Linux Foundation hides the plain initializer, and an extension can't bring it back under its own name.
  @_disfavoredOverload public convenience init(_nothing: Void = ()) { self.init(value: true) }
}

#if !SIM_OBJC_RUNTIME
extension NSCompoundPredicate {
  /// `NSCompoundPredicate()` at Apple: all of no conditions. The argument is there because an extension can't override `init()`.
  public convenience init(_none: Void = ()) { self.init(type: .and, subpredicates: []) }
}
#endif
