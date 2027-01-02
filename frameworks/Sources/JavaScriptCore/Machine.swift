@_exported import Foundation
@_implementationOnly import CJavaScript

/// Something of Swift's that JavaScript holds.
final class Held {
  let object: Any, call: (([JSValue]) throws -> Any?)?, drops: Drops
  init(_ object: Any, _ call: (([JSValue]) throws -> Any?)? = nil, _ drops: Drops) { self.object = object; self.call = call; self.drops = drops }
}
/// What JavaScript let go of. It is freed once QuickJS is not working, because it may free values itself.
final class Drops { var list: [Unmanaged<Held>] = [] }

open class JSVirtualMachine: NSObject, @unchecked Sendable {
  let lock = NSRecursiveLock(), drops = Drops(); fileprivate let raw: OpaquePointer; private var depth = 0, busy = false
  private static let hooks: Void = js_set_hooks({ object, context, this, arguments, count, thrown in
    guard let owner = js_context_owner(context) else { return js_new_undefined(context) }
    let context = Unmanaged<JSContext>.fromOpaque(owner).takeUnretainedValue()
    let held = Unmanaged<Held>.fromOpaque(object!).takeUnretainedValue()
    return context.called(held, this!, (0..<Int(count)).map { arguments![$0]! }, &thrown!.pointee)
  }, { object in let held = Unmanaged<Held>.fromOpaque(object!); held._withUnsafeGuaranteedRef { $0.drops }.list.append(held) })
  public override init() { _ = Self.hooks; raw = js_machine_new() }
  /// Apple's may answer nil, so apps unwrap it.
  public convenience init?(_ nothing: Void = ()) { self.init() }
  deinit { js_machine_free(raw); while let held = drops.list.popLast() { held.release() } }
  func newContext(_ owner: JSContext) -> OpaquePointer { lock.withLock { js_enter(raw); return js_context_new(raw, Unmanaged.passUnretained(owner).toOpaque()) } }
  func freeContext(_ context: OpaquePointer) { lock.withLock { js_enter(raw); js_context_free(context) }; free() }
  /// All work in the machine goes through here: one thread at a time. When the outermost work is over, promises go on.
  func use<T>(_ context: OpaquePointer, jobs: Bool = false, _ body: () -> T) -> T {
    lock.lock(); if depth == 0 { js_enter(raw) }; depth += 1; busy = busy || jobs
    let result = body()
    if depth == 1, busy { busy = false; js_run_jobs(context) }
    depth -= 1; let last = depth == 0; lock.unlock(); if last { free() }
    return result
  }
  private func free() { let gone = lock.withLock { let list = drops.list; drops.list = []; return list }; for held in gone { held.release() } }
  open func addManagedReference(_ object: Any!, withOwner owner: Any!) {}
  open func removeManagedReference(_ object: Any!, withOwner owner: Any!) {}
}

/// A call from JavaScript into Swift, on this thread.
private final class Frame { let context: JSContext, this: JSValue, callee: JSValue?, arguments: [JSValue]; init(_ c: JSContext, _ t: JSValue, _ a: [JSValue]) { context = c; this = t; callee = nil; arguments = a } }
private final class Frames { var list: [Frame] = [] }
private var frames: Frames {
  let own = Thread.current.threadDictionary
  if let found = own["JavaScriptCore"] as? Frames { return found }
  let new = Frames(); own["JavaScriptCore"] = new; return new
}

open class JSContext: NSObject, @unchecked Sendable {
  public let virtualMachine: JSVirtualMachine!
  open var name: String!, isInspectable = false
  open var exceptionHandler: ((JSContext?, JSValue?) -> Void)! = { context, error in context?.exception = error }
  private(set) var raw: OpaquePointer!
  /// Only the pointer, because a JSValue holds its context.
  private var thrown: OpaquePointer?
  public init!(virtualMachine: JSVirtualMachine! = JSVirtualMachine()) {
    self.virtualMachine = virtualMachine; super.init(); raw = virtualMachine.newContext(self)
    // Apple's console writes only to Safari's inspector.
    _ = evaluateScript("globalThis.console = Object.fromEntries(['log', 'debug', 'info', 'warn', 'error', 'assert', 'trace', 'time', 'timeEnd', 'group', 'groupEnd', 'count', 'table', 'dir', 'clear'].map(name => [name, () => {}]))")
  }
  /// What `jsValueRef` and the C functions gave out. It lives as long as the context, in place of Apple's garbage collector.
  private var given: [OpaquePointer] = []
  func give(_ value: OpaquePointer) -> JSValueRef { use { given.append(js_retain(raw, value)!); return given.last! } }
  /// The exported members of each class, or nil for classes without any. Only the pointers, as above.
  var prototypes: [ObjectIdentifier: OpaquePointer?] = [:]
  deinit { virtualMachine.use(raw) { for case let value? in prototypes.values { js_release(raw, value) } }; if !given.isEmpty { virtualMachine.use(raw) { for value in given { js_release(raw, value) } } }; if let thrown { virtualMachine.use(raw) { js_release(raw, thrown) } }; virtualMachine.freeContext(raw) }
  open var exception: JSValue! {
    get { thrown.map { old in JSValue(owned: use { js_retain(raw, old)! }, self) } }
    set { use { if let thrown { js_release(raw, thrown) }; thrown = newValue.map { js_retain(raw, $0.raw) } } }
  }
  open var globalObject: JSValue! { JSValue(owned: use { js_global(raw)! }, self) }
  open class func current() -> JSContext! { frames.list.last?.context }
  open class func currentThis() -> JSValue! { frames.list.last?.this }
  open class func currentCallee() -> JSValue! { frames.list.last?.callee }
  open class func currentArguments() -> [Any]! { frames.list.last?.arguments }
  @discardableResult open func evaluateScript(_ script: String!) -> JSValue! { evaluateScript(script, withSourceURL: nil) }
  @discardableResult open func evaluateScript(_ script: String!, withSourceURL url: URL!) -> JSValue! {
    var script = script ?? ""
    return answer { script.withUTF8 { code in
      // QuickJS needs a zero after the code.
      let copy = UnsafeMutablePointer<CChar>.allocate(capacity: code.count + 1); defer { copy.deallocate() }
      code.withMemoryRebound(to: CChar.self) { if let base = $0.baseAddress { copy.update(from: base, count: code.count) } }; copy[code.count] = 0
      return js_eval(raw, copy, code.count, url?.absoluteString ?? "")
    } }
  }
  open func objectForKeyedSubscript(_ key: Any!) -> JSValue! { globalObject.objectForKeyedSubscript(key) }
  open func setObject(_ object: Any!, forKeyedSubscript key: (NSCopying & NSObjectProtocol)!) { globalObject.setObject(object, forKeyedSubscript: key) }
  public func setObject<each A, R>(_ function: @escaping (repeat each A) -> R, forKeyedSubscript key: (NSCopying & NSObjectProtocol)!) { globalObject.setObject(function, forKeyedSubscript: key) }

  func use<T>(jobs: Bool = false, _ body: () -> T) -> T { virtualMachine.use(raw, jobs: jobs, body) }
  /// Runs JavaScript. If it throws, the handler hears of it and the answer is undefined.
  func answer(_ body: () -> OpaquePointer?) -> JSValue {
    use(jobs: true) { if let found = body() { return JSValue(owned: found, self) }; failed(); return JSValue(owned: js_new_undefined(raw), self) }
  }
  func failed() { let error = JSValue(owned: js_take_exception(raw), self); exceptionHandler?(self, error) }
  func function(_ call: @escaping ([JSValue]) throws -> Any?) -> OpaquePointer { js_new_function(raw, Unmanaged.passRetained(Held((), call, virtualMachine.drops)).toOpaque()) }
  /// Another reference to what a value holds. The value itself has to live until then, which its pointer alone doesn't ensure.
  func retained(_ value: JSValue) -> OpaquePointer { withExtendedLifetime(value) { js_retain(raw, value.raw) } }
  func wrapper(_ object: Any) -> OpaquePointer { js_new_wrapper(raw, Unmanaged.passRetained(Held(object, nil, virtualMachine.drops)).toOpaque()) }
  fileprivate func called(_ held: Held, _ this: OpaquePointer, _ arguments: [OpaquePointer], _ throwing: inout Bool) -> OpaquePointer {
    let values = arguments.map { JSValue(owned: js_retain(raw, $0), self) }, before = exception; exception = nil
    let frames = frames; frames.list.append(Frame(self, JSValue(owned: js_retain(raw, this), self), values)); defer { frames.list.removeLast(); exception = before }
    do {
      let result = try held.call!(values)
      if let error = exception { throwing = true; return retained(error) }
      return make(result)
    } catch {
      throwing = true; let text = (error as? Mismatch)?.text ?? "\(error)"
      return retained(JSValue(newErrorFromMessage: text, in: self, kind: error is Mismatch ? "TypeError" : "Error"))
    }
  }
}
struct Mismatch: Error { let text: String }

// Swift to JavaScript
private protocol Maybe { var inside: Any? { get } }
extension Optional: Maybe { fileprivate var inside: Any? { map { $0 as Any } } }
extension JSContext {
  /// A new reference to the value for an object: by copy for text, numbers, dates and collections, else a wrapper of the object itself.
  func make(_ object: Any?) -> OpaquePointer {
    guard var object else { return js_new_undefined(raw) }
    while let maybe = object as? any Maybe, type(of: object) is any Maybe.Type { guard let inside = maybe.inside else { return js_new_undefined(raw) }; object = inside }
    func text(_ text: String) -> OpaquePointer { var text = text; return text.withUTF8 { utf8 in utf8.withMemoryRebound(to: CChar.self) { js_new_string(raw, $0.baseAddress ?? UnsafePointer(bitPattern: 1)!, utf8.count) } } }
    switch object {
    case let value as JSValue: return retained(value)
    case is Void: return js_new_undefined(raw)
    case is NSNull: return js_new_null(raw)
    case let value as String: return text(value)
    case let value as NSNumber where type(of: object) is NSNumber.Type: return String(cString: value.objCType) == "c" ? js_new_bool(raw, value.boolValue) : js_new_number(raw, value.doubleValue)
    case let value as Bool where type(of: object) == Bool.self: return js_new_bool(raw, value)
    case let value as any BinaryInteger: return js_new_number(raw, Double(value))
    case let value as any BinaryFloatingPoint: return js_new_number(raw, Double(value))
    case let value as Date: return js_new_date(raw, value.timeIntervalSince1970 * 1000)
    case let value as [Any]:
      let array = js_new_array(raw)!
      for (i, item) in value.enumerated() { let key = js_new_number(raw, Double(i)), item = make(item); _ = js_set_key(raw, array, key, item); js_release(raw, key); js_release(raw, item) }
      return array
    case let value as [AnyHashable: Any]:
      let object = js_new_object(raw)!
      for (name, item) in value { let key = text("\(name.base)"), item = make(item); _ = js_set_key(raw, object, key, item); js_release(raw, key); js_release(raw, item) }
      return object
    case let value as Substring: return text(String(value))
    default:
      if let call = guessed(object) { return function(call) }
      #if _runtime(_ObjC)
      if let value = exported(object) { return value }
      #endif
      return wrapper(object)
    }
  }
}

// JavaScript to Swift, for the parameters of functions
private func convert<A>(_ type: A.Type, _ value: JSValue?, _ context: JSContext) throws -> A {
  if let same = value as? A, type == JSValue.self || type == JSValue?.self { return same }
  let value = value ?? JSValue(undefinedIn: context)!
  func done(_ found: Any?) throws -> A { if let found = found as? A { return found }; throw Mismatch(text: "Argument is not a \(type)") }
  switch type {
  case is String.Type, is NSString.Type: return try done(value.toString())
  case is Bool.Type: return try done(value.toBool())
  case is Double.Type: return try done(value.toDouble()); case is Float.Type: return try done(Float(value.toDouble())); case is CGFloat.Type: return try done(CGFloat(value.toDouble()))
  case is Int.Type: let number = value.toDouble(); return try done(number.isFinite ? Int(exactly: number.rounded(.towardZero)) ?? 0 : 0)
  case is Int32.Type: return try done(value.toInt32()); case is UInt32.Type: return try done(value.toUInt32()); case is UInt.Type: return try done(UInt(max(0, value.toDouble().isFinite ? value.toDouble() : 0)))
  case is NSNumber.Type: return try done(value.toNumber())
  case is Date.Type: return try done(value.toDate())
  default: break
  }
  if let object = value.toObject() { return try done(object) }
  if let none = type as? any ExpressibleByNilLiteral.Type { return none.init(nilLiteral: ()) as! A }
  if type == Any.self { return NSNull() as! A }
  throw Mismatch(text: "Argument is not a \(type)")
}
func callable<each A, R>(_ function: @escaping (repeat each A) -> R) -> ([JSValue]) throws -> Any? {
  { arguments in
    let context = JSContext.current()!; var next = 0
    func take<T>(_ type: T.Type) throws -> T { defer { next += 1 }; return try convert(type, next < arguments.count ? arguments[next] : nil, context) }
    return function(repeat try take((each A).self))
  }
}
/// Finds how to call a function that arrives as Any, for the usual types of parameters and results.
private func guessed(_ object: Any) -> (([JSValue]) throws -> Any?)? {
  typealias Call = ([JSValue]) throws -> Any?
  guard String(describing: type(of: object)).contains("->") else { return nil }
  func result() -> Call? {
    if let f = object as? () -> Void { return callable(f) }
    if let f = object as? () -> String { return callable(f) }
    if let f = object as? () -> JSValue { return callable(f) }
    if let f = object as? () -> JSValue? { return callable(f) }
    if let f = object as? () -> Any { return callable(f) }
    if let f = object as? () -> Any? { return callable(f) }
    if let f = object as? () -> Bool { return callable(f) }
    if let f = object as? () -> Int { return callable(f) }
    if let f = object as? () -> Double { return callable(f) }
    if let f = object as? () -> [String: Any] { return callable(f) }
    if let f = object as? () -> String? { return callable(f) }
    if let f = object as? () -> [Any] { return callable(f) }
    return nil
  }
  func result<A>(_: A.Type) -> Call? {
    if let f = object as? (A) -> Void { return callable(f) }
    if let f = object as? (A) -> String { return callable(f) }
    if let f = object as? (A) -> JSValue { return callable(f) }
    if let f = object as? (A) -> JSValue? { return callable(f) }
    if let f = object as? (A) -> Any { return callable(f) }
    if let f = object as? (A) -> Any? { return callable(f) }
    if let f = object as? (A) -> Bool { return callable(f) }
    if let f = object as? (A) -> Int { return callable(f) }
    if let f = object as? (A) -> Double { return callable(f) }
    if let f = object as? (A) -> [String: Any] { return callable(f) }
    if let f = object as? (A) -> String? { return callable(f) }
    if let f = object as? (A) -> [Any] { return callable(f) }
    return nil
  }
  func result<A, B>(_: A.Type, _: B.Type) -> Call? {
    if let f = object as? (A, B) -> Void { return callable(f) }
    if let f = object as? (A, B) -> String { return callable(f) }
    if let f = object as? (A, B) -> JSValue { return callable(f) }
    if let f = object as? (A, B) -> JSValue? { return callable(f) }
    if let f = object as? (A, B) -> Any { return callable(f) }
    if let f = object as? (A, B) -> Any? { return callable(f) }
    if let f = object as? (A, B) -> Bool { return callable(f) }
    if let f = object as? (A, B) -> Int { return callable(f) }
    if let f = object as? (A, B) -> Double { return callable(f) }
    if let f = object as? (A, B) -> [String: Any] { return callable(f) }
    if let f = object as? (A, B) -> String? { return callable(f) }
    if let f = object as? (A, B) -> [Any] { return callable(f) }
    return nil
  }
  func result<A, B, C>(_: A.Type, _: B.Type, _: C.Type) -> Call? {
    if let f = object as? (A, B, C) -> Void { return callable(f) }
    if let f = object as? (A, B, C) -> String { return callable(f) }
    if let f = object as? (A, B, C) -> JSValue { return callable(f) }
    if let f = object as? (A, B, C) -> JSValue? { return callable(f) }
    if let f = object as? (A, B, C) -> Any { return callable(f) }
    if let f = object as? (A, B, C) -> Any? { return callable(f) }
    if let f = object as? (A, B, C) -> Bool { return callable(f) }
    if let f = object as? (A, B, C) -> Int { return callable(f) }
    if let f = object as? (A, B, C) -> Double { return callable(f) }
    if let f = object as? (A, B, C) -> [String: Any] { return callable(f) }
    if let f = object as? (A, B, C) -> String? { return callable(f) }
    if let f = object as? (A, B, C) -> [Any] { return callable(f) }
    return nil
  }
  func first<T>(_ type: T.Type) -> Call? {
    if let found = result(type) { return found }
    if let found = result(type, type) { return found }
    if let found = result(type, type, type) { return found }
    if let found = result(type, JSValue.self) { return found }
    if let found = result(type, String.self) { return found }
    if let found = result(type, Any.self) { return found }
    return result(type, [String: Any].self)
  }
  if let found = result() { return found }
  if let found = first(String.self) { return found }
  if let found = first(JSValue.self) { return found }
  if let found = first(Any.self) { return found }
  if let found = first(Double.self) { return found }
  if let found = first(Int.self) { return found }
  if let found = first(Bool.self) { return found }
  if let found = first([String: Any].self) { return found }
  if let found = first([Any].self) { return found }
  if let found = first(JSValue?.self) { return found }
  if let found = first(String?.self) { return found }
  if let found = first(Any?.self) { return found }
  return nil
}
