import Foundation
@_implementationOnly import CJavaScript

/// The attributes of a property.
public let JSPropertyDescriptorWritableKey = "writable", JSPropertyDescriptorEnumerableKey = "enumerable", JSPropertyDescriptorConfigurableKey = "configurable"
public let JSPropertyDescriptorValueKey = "value", JSPropertyDescriptorGetKey = "get", JSPropertyDescriptorSetKey = "set"
public typealias JSValueProperty = Any
/// Only the name: the methods of an exported object are not seen by scripts. Give scripts functions instead.
public protocol JSExport {}

open class JSValue: NSObject, @unchecked Sendable {
  public let context: JSContext!
  let raw: OpaquePointer
  init(owned raw: OpaquePointer, _ context: JSContext) { self.raw = raw; self.context = context }
  deinit { let raw = raw, context = context!; context.use { js_release(context.raw, raw) } }
  private var c: OpaquePointer { context.raw }
  /// A value that belongs to no script
  public override convenience init() { self.init(undefinedIn: JSContext()) }

  public convenience init!(object: Any!, in context: JSContext!) { self.init(owned: context.use { context.make(object) }, context) }
  public convenience init!(bool value: Bool, in context: JSContext!) { self.init(object: value, in: context) }
  public convenience init!(double value: Double, in context: JSContext!) { self.init(object: value, in: context) }
  public convenience init!(int32 value: Int32, in context: JSContext!) { self.init(object: value, in: context) }
  public convenience init!(uInt32 value: UInt32, in context: JSContext!) { self.init(object: value, in: context) }
  public convenience init!(newObjectIn context: JSContext!) { self.init(owned: context.use { js_new_object(context.raw) }, context) }
  public convenience init!(newArrayIn context: JSContext!) { self.init(owned: context.use { js_new_array(context.raw) }, context) }
  public convenience init!(nullIn context: JSContext!) { self.init(owned: context.use { js_new_null(context.raw) }, context) }
  public convenience init!(undefinedIn context: JSContext!) { self.init(owned: context.use { js_new_undefined(context.raw) }, context) }
  public convenience init!(newSymbolFromDescription description: String!, in context: JSContext!) { self.init(owned: context.use { js_new_symbol(context.raw, description) }, context) }
  public convenience init!(newRegularExpressionFromPattern pattern: String!, flags: String!, in context: JSContext!) { self.init(copy: context.objectForKeyedSubscript("RegExp").construct(withArguments: [pattern!, flags!])) }
  public convenience init!(newErrorFromMessage message: String!, in context: JSContext!) { self.init(newErrorFromMessage: message, in: context, kind: "Error") }
  convenience init(newErrorFromMessage message: String, in context: JSContext, kind: String) { self.init(copy: context.objectForKeyedSubscript(kind).construct(withArguments: [message])) }
  public convenience init!(newPromiseIn context: JSContext!, fromExecutor body: ((JSValue?, JSValue?) -> Void)!) {
    var resolve: OpaquePointer?, reject: OpaquePointer?
    let raw = context.use { js_new_promise(context.raw, &resolve, &reject)! }
    self.init(owned: raw, context); body(JSValue(owned: resolve!, context), JSValue(owned: reject!, context))
  }
  public convenience init!(newPromiseResolvedWithResult result: Any!, in context: JSContext!) { self.init(newPromiseIn: context) { resolve, _ in resolve!.call(withArguments: [result as Any]) } }
  public convenience init!(newPromiseRejectedWithReason reason: Any!, in context: JSContext!) { self.init(newPromiseIn: context) { _, reject in reject!.call(withArguments: [reason as Any]) } }
  private convenience init(copy value: JSValue) { self.init(owned: value.context.use { js_retain(value.c, value.raw) }, value.context) }

  private var kind: js_kind { context.use { js_kind_of(c, raw) } }
  open var isUndefined: Bool { kind == js_undefined }
  open var isNull: Bool { kind == js_null }
  open var isBoolean: Bool { kind == js_bool }
  open var isNumber: Bool { kind == js_number }
  open var isString: Bool { kind == js_string }
  open var isSymbol: Bool { kind == js_symbol }
  open var isBigInt: Bool { kind == js_bigint }
  open var isObject: Bool { [js_object, js_array, js_date, js_function].contains(kind) }
  open var isArray: Bool { kind == js_array }
  open var isDate: Bool { kind == js_date }

  private func truth(_ body: () -> Int32) -> Bool { context.use(jobs: true) { let answer = body(); if answer < 0 { context.failed() }; return answer > 0 } }
  /*override*/ open func isEqual(to value: Any!) -> Bool { let other = JSValue(object: value, in: context)!; return truth { js_equal(c, raw, other.raw, true) } }
  open func isEqualWithTypeCoercion(to value: Any!) -> Bool { let other = JSValue(object: value, in: context)!; return truth { js_equal(c, raw, other.raw, false) } }
  open func isInstance(of value: Any!) -> Bool { let other = JSValue(object: value, in: context)!; return truth { js_instance_of(c, raw, other.raw) } }

  open func toBool() -> Bool { context.use { js_to_bool(c, raw) } }
  open func toDouble() -> Double { context.use(jobs: true) { var number = 0.0; if js_to_double(c, raw, &number) { return number }; context.failed(); return .nan } }
  /// Wraps around, as JavaScript's own `| 0` does.
  open func toInt32() -> Int32 { let number = toDouble().rounded(.towardZero); return number.isFinite ? Int32(truncatingIfNeeded: Int64(number.truncatingRemainder(dividingBy: 4294967296))) : 0 }
  open func toUInt32() -> UInt32 { UInt32(bitPattern: toInt32()) }
  open func toNumber() -> NSNumber! { isBoolean ? NSNumber(value: toBool()) : NSNumber(value: toDouble()) }
  open func toString() -> String! {
    context.use(jobs: true) {
      var length = 0; guard let text = js_to_string(c, raw, &length) else { context.failed(); return nil }
      defer { free(text) }; return String(decoding: UnsafeRawBufferPointer(start: text, count: length), as: UTF8.self)
    }
  }
  open func toDate() -> Date! { let number = toDouble(); return number.isFinite ? Date(timeIntervalSince1970: number / 1000) : nil }
  open func toArray() -> [Any]! { isArray ? toObject() as? [Any] : nil }
  open func toDictionary() -> [AnyHashable: Any]! {
    guard isObject else { return nil }
    return isArray ? Dictionary(uniqueKeysWithValues: toArray().enumerated().map { (AnyHashable("\($0.offset)"), $0.element) }) : members([])
  }
  open func toObject() -> Any! { object([]) }
  open func toObjectOf(_ expected: AnyClass!) -> Any! { toObject().flatMap { type(of: $0) as? AnyClass == expected || (($0 as? NSObject)?.isKind(of: expected) ?? false) ? $0 : nil } }
  private func members(_ path: [JSValue]) -> [AnyHashable: Any] {
    let keys = context.answer { js_keys(c, raw) }; var found: [AnyHashable: Any] = [:]
    for i in 0..<keys.count { let key = keys.atIndex(i)!; if let value = objectForKeyedSubscript(key).object(path + [self]) { found[key.toString()!] = value } }
    return found
  }
  private var count: Int { context.use { var length = 0.0; let size = js_get(c, raw, "length", 6); defer { if let size { js_release(c, size) } }; return size.map { js_to_double(c, $0, &length) } == true ? Int(length) : 0 } }
  private func object(_ path: [JSValue]) -> Any? {
    switch kind {
    case js_undefined: return nil
    case js_null: return NSNull()
    case js_bool, js_number: return toNumber()
    case js_string, js_bigint: return toString()
    case js_date: return toDate()
    case js_symbol: return self
    default: break
    }
    if let held = context.use({ js_wrapped(raw).map { Unmanaged<Held>.fromOpaque($0).takeUnretainedValue() } }) { return held.object }
    // An object that contains itself ends there.
    if path.contains(where: { isEqual(to: $0) }) { return nil }
    if isArray { return (0..<count).map { atIndex($0).object(path + [self]) ?? NSNull() } }
    return members(path) as [AnyHashable: Any]
  }

  open func objectForKeyedSubscript(_ key: Any!) -> JSValue! { let key = JSValue(object: key, in: context)!; return context.answer { js_get_key(c, raw, key.raw) } }
  open func objectAtIndexedSubscript(_ index: Int) -> JSValue! { objectForKeyedSubscript(index) }
  private func set(_ value: JSValue, _ key: Any) { let key = JSValue(object: key, in: context)!; _ = truth { js_set_key(c, raw, key.raw, value.raw) ? 1 : -1 } }
  open func setObject(_ object: Any!, forKeyedSubscript key: Any!) { set(JSValue(object: object, in: context), key!) }
  public func setObject<each A, R>(_ function: @escaping (repeat each A) -> R, forKeyedSubscript key: Any!) { set(JSValue(owned: context.use { context.function(callable(function)) }, context), key!) }
  open func setObject(_ object: Any!, atIndexedSubscript index: Int) { setObject(object, forKeyedSubscript: index) }
  open func atIndex(_ index: Int) -> JSValue! { objectForKeyedSubscript(index) }
  open func setValue(_ value: Any!, at index: Int) { setObject(value, forKeyedSubscript: index) }
  open func forProperty(_ property: Any!) -> JSValue! { objectForKeyedSubscript(property) }
  open func setValue(_ value: Any!, forProperty property: Any!) { setObject(value, forKeyedSubscript: property) }
  @discardableResult open func deleteProperty(_ property: Any!) -> Bool { let key = JSValue(object: property, in: context)!; return truth { js_delete_key(c, raw, key.raw) } }
  open func hasProperty(_ property: Any!) -> Bool { let key = JSValue(object: property, in: context)!; return truth { js_has_key(c, raw, key.raw) } }
  open func defineProperty(_ property: Any!, descriptor: Any!) { context.objectForKeyedSubscript("Object").invokeMethod("defineProperty", withArguments: [self, property!, descriptor!]) }

  private func pass(_ arguments: [Any]?, _ body: (UnsafeMutablePointer<OpaquePointer?>?, Int32) -> OpaquePointer?) -> JSValue {
    let values = (arguments ?? []).map { JSValue(object: $0, in: context)! }; var raw: [OpaquePointer?] = values.map(\.raw)
    return withExtendedLifetime(values) { context.answer { raw.withUnsafeMutableBufferPointer { body($0.baseAddress, Int32($0.count)) } } }
  }
  @discardableResult open func call(withArguments arguments: [Any]!) -> JSValue! { pass(arguments) { js_call(c, raw, nil, $0, $1) } }
  @discardableResult open func construct(withArguments arguments: [Any]!) -> JSValue! { pass(arguments) { js_construct(c, raw, $0, $1) } }
  @discardableResult open func invokeMethod(_ method: String!, withArguments arguments: [Any]!) -> JSValue! { let function = objectForKeyedSubscript(method)!; return pass(arguments) { js_call(c, function.raw, raw, $0, $1) } }
  open override var description: String { toString() ?? "" }

  public convenience init!(point: CGPoint, in context: JSContext!) { self.init(object: ["x": point.x, "y": point.y], in: context) }
  public convenience init!(size: CGSize, in context: JSContext!) { self.init(object: ["width": size.width, "height": size.height], in: context) }
  public convenience init!(rect: CGRect, in context: JSContext!) { self.init(object: ["x": rect.minX, "y": rect.minY, "width": rect.width, "height": rect.height], in: context) }
  public convenience init!(range: NSRange, in context: JSContext!) { self.init(object: ["location": range.location, "length": range.length], in: context) }
  open func toPoint() -> CGPoint { CGPoint(x: forProperty("x").toDouble(), y: forProperty("y").toDouble()) }
  open func toSize() -> CGSize { CGSize(width: forProperty("width").toDouble(), height: forProperty("height").toDouble()) }
  open func toRect() -> CGRect { CGRect(origin: toPoint(), size: toSize()) }
  open func toRange() -> NSRange { NSRange(location: Int(forProperty("location").toInt32()), length: Int(forProperty("length").toInt32())) }
}
open class JSManagedValue: NSObject, @unchecked Sendable {
  open private(set) var value: JSValue!
  public init!(value: JSValue!) { self.value = value }
  public convenience init!(value: JSValue!, andOwner owner: Any!) { self.init(value: value) }
}
