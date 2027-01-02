import JavaScriptCore

final class Thing { let name: String; init(_ name: String) { self.name = name }; deinit { Thing.gone += 1 }; nonisolated(unsafe) static var gone = 0 }
@main struct Tests {
  static func main() async {
    let js = JSContext()!
    same(js.evaluateScript("1 + 2").toInt32(), 3, "sum"); same(js.evaluateScript("`a${[1, 2].map(x => x * 2).join('-')}é😀`").toString(), "a2-4é😀", "text"); check(js.evaluateScript("undefined").isUndefined && js.evaluateScript("null").isNull && js.evaluateScript("[]").isArray, "kinds")
    same(js.evaluateScript("-1").toUInt32(), 4294967295, "wraps"); same(js.evaluateScript("4294967297.9").toInt32(), 1, "wraps too"); same(js.evaluateScript("'x' * 1").toDouble().isNaN, true, "no number")
    same(js.evaluateScript("(function() {})").isObject, true, "a function is an object"); same(js.evaluateScript("true").toNumber(), NSNumber(value: true), "a number of a truth")

    // To Swift and back
    let all = js.evaluateScript("({name: 'A', list: [1, 2.5, null, 'x'], deep: {ok: true}, none: undefined, when: new Date(86400000)})").toDictionary()!
    same(all["name"] as? String, "A", "name"); same((all["list"] as? [Any])?.count, 4, "list"); same((all["list"] as? [Any])?[0] as? Int, 1, "a whole number"); same((all["list"] as? [Any])?[1] as? Double, 2.5, "a number"); check((all["list"] as? [Any])?[2] is NSNull, "null")
    same((all["deep"] as? [String: Any])?["ok"] as? Bool, true, "deeper"); check(all["none"] == nil, "nothing"); same(all["when"] as? Date, Date(timeIntervalSince1970: 86400), "a date")
    same(js.evaluateScript("[1, 2, 3]").toArray() as? [Int], [1, 2, 3], "numbers"); same(js.evaluateScript("['a', 'b']").toArray() as? [String], ["a", "b"], "texts"); same(js.evaluateScript("let o = {a: 1}; o.me = o; o").toDictionary().count, 1, "contains itself")
    js.setObject(["a": [1, true, "t", Date(timeIntervalSince1970: 1)], "b": NSNull()] as [String: Any], forKeyedSubscript: "given" as NSString)
    same(js.evaluateScript("JSON.stringify(given, ['a', 'b'])").toString(), #"{"a":[1,true,"t","1970-01-01T00:00:01.000Z"],"b":null}"#, "a dictionary"); same(js.evaluateScript("typeof given.a[1]").toString(), "boolean", "truth stays truth")
    js.setObject(UInt8(7), forKeyedSubscript: "small" as NSString); js.setObject(CGFloat(0.5), forKeyedSubscript: "half" as NSString); js.setObject(String?.none as Any, forKeyedSubscript: "none" as NSString); same(js.evaluateScript("[small, half, none].join()").toString(), "7,0.5,", "numbers and nothing")

    // Functions of Swift
    let shout: (String) -> String = { $0.uppercased() + "!" }; js.setObject(shout, forKeyedSubscript: "shout" as NSString); same(js.evaluateScript("shout('hi')").toString(), "HI!", "calls Swift")
    js.setObject({ (a: Int, b: Double, more: [String: Any]?) -> [String: Any] in ["sum": Double(a) + b, "more": more?["x"] ?? "none"] }, forKeyedSubscript: "add" as NSString); same(js.evaluateScript("let r = add(2.9, 0.5, {x: 5}); r.sum + r.more").toDouble(), 7.5, "several parameters"); same(js.evaluateScript("add(1, 1).more").toString(), "none", "a missing one")
    var logged: [String] = []; let console = js.objectForKeyedSubscript("console")!; console.setObject({ (text: JSValue) in logged.append(text.toString()) }, forKeyedSubscript: "log"); js.evaluateScript("console.log('one'); console.log([1, 2]); console.warn('unheard')"); same(logged, ["one", "1,2"], "console")
    js.setObject({ () -> Void in logged = JSContext.currentArguments()!.map { "\($0)" } }, forKeyedSubscript: "args" as NSString); js.evaluateScript("args('a', 2, false)"); same(logged, ["a", "2", "false"], "current arguments"); check(JSContext.current() == nil, "not in a call")
    js.setObject({ () -> String in JSContext.currentThis().forProperty("name").toString() }, forKeyedSubscript: "me" as NSString); same(js.evaluateScript("({name: 'N', me}).me()").toString(), "N", "this")
    js.setObject(["twice": { (x: Double) -> Double in x * 2 } as (Double) -> Double] as [String: Any], forKeyedSubscript: "kit" as NSString); same(js.evaluateScript("kit.twice(4)").toInt32(), 8, "a function inside a dictionary")
    js.setObject({ (then: JSValue) in then.call(withArguments: ["back"]) }, forKeyedSubscript: "later" as NSString); same(js.evaluateScript("let got; later(x => { got = x }); got").toString(), "back", "calls back")

    // The C interface's promise, settled from outside
    var settle: JSValueRef!, refuse: JSValueRef!; let promise: JSValue! = JSValue(jsValueRef: JSObjectMakeDeferredPromise(js.jsGlobalContextRef, &settle, &refuse, nil), in: js)
    js.setObject(promise, forKeyedSubscript: "promise" as NSString); js.evaluateScript("let kept; promise.then(x => { kept = x })"); JSValue(jsValueRef: settle, in: js).call(withArguments: ["done"])
    same(js.evaluateScript("kept").toString(), "done", "a promise settled from outside"); check(JSValue().isUndefined, "a value of no script")

    // Errors
    check(js.exception == nil, "none yet"); check(js.evaluateScript("nothing.here").isUndefined, "undefined"); check(js.exception.toString().hasPrefix("ReferenceError"), "kept"); js.exception = nil
    var heard: [String] = []; js.exceptionHandler = { _, error in heard.append(error!.toString()) }; js.evaluateScript("throw new TypeError('bad')"); js.evaluateScript("let ="); same(heard.first, "TypeError: bad", "heard"); check(heard.last?.hasPrefix("SyntaxError") == true, "syntax"); check(js.exception == nil, "the handler has it")
    js.setObject({ () -> Void in JSContext.current().exception = JSValue(newErrorFromMessage: "from Swift", in: JSContext.current()) }, forKeyedSubscript: "fail" as NSString); same(js.evaluateScript("try { fail(); 'no' } catch (e) { e.message }").toString(), "from Swift", "thrown in Swift")
    heard = []; js.evaluateScript("(function f() { f() })()"); same(heard.first?.hasPrefix("RangeError") ?? false, true, "too deep: \(heard)")

    // Objects
    let point = js.evaluateScript("class P { constructor(x) { this.x = x } plus(n) { return this.x + n } }; P")!.construct(withArguments: [3])!; same(point.invokeMethod("plus", withArguments: [4]).toInt32(), 7, "a method"); check(point.isInstance(of: js.evaluateScript("P")), "instance")
    point.setValue(10, forProperty: "x"); same(point.forProperty("x").toInt32(), 10, "set"); check(point.hasProperty("x") && point.deleteProperty("x") && !point.hasProperty("x"), "deleted")
    let list = JSValue(newArrayIn: js)!; list.setValue("a", at: 0); list.setValue("b", at: 2); same(list.forProperty("length").toInt32(), 3, "length"); check(list.atIndex(1).isUndefined, "a hole")
    check(JSValue(int32: 1, in: js).isEqual(to: 1) && !JSValue(int32: 1, in: js).isEqual(to: "1") && JSValue(int32: 1, in: js).isEqualWithTypeCoercion(to: "1"), "equal"); same(JSValue(newRegularExpressionFromPattern: "b+", flags: "g", in: js).toString(), "/b+/g", "expression"); same(JSValue(rect: CGRect(x: 1, y: 2, width: 3, height: 4), in: js).toRect(), CGRect(x: 1, y: 2, width: 3, height: 4), "a frame")

    // Promises go on when the outermost call is over.
    js.evaluateScript("var steps = []; (async () => { steps.push(1); await null; steps.push(3) })(); steps.push(2)"); same(js.evaluateScript("steps.join('')").toString(), "123", "promises")
    var complete: JSValue?; js.setObject(JSValue(newPromiseIn: js) { done, _ in complete = done }, forKeyedSubscript: "wait" as NSString); js.evaluateScript("var end = 'waiting'; wait.then(x => { end = x })"); same(js.evaluateScript("end").toString(), "waiting", "not yet"); complete!.call(withArguments: ["done"]); same(js.evaluateScript("end").toString(), "done", "a promise of Swift's")

    // Memory, two contexts, many threads
    do { let own = JSContext()!; own.setObject(Thing("t"), forKeyedSubscript: "thing" as NSString); same((own.evaluateScript("thing").toObject() as? Thing)?.name, "t", "the same object"); let held = Thing("held"); own.setObject({ () -> String in held.name }, forKeyedSubscript: "f" as NSString); same(own.evaluateScript("f()").toString(), "held", "captured") }
    same(Thing.gone, 2, "all freed"); let other = JSContext(virtualMachine: js.virtualMachine)!; other.evaluateScript("var x = 5"); check(js.evaluateScript("typeof x").toString() == "undefined", "apart"); js.setObject(other.evaluateScript("({y: 6})"), forKeyedSubscript: "shared" as NSString); same(js.evaluateScript("shared.y").toInt32(), 6, "shared")
    js.evaluateScript("var n = 0"); await withTaskGroup(of: Void.self) { group in for _ in 0..<8 { group.addTask { for _ in 0..<200 { _ = js.evaluateScript("n = n + 1; ({a: [n]})").toDictionary() } } } }; same(js.evaluateScript("n").toInt32(), 1600, "many threads")
    let start = Date(); js.evaluateScript("function fib(n) { return n < 2 ? n : fib(n - 1) + fib(n - 2) }; fib(25)"); print("  fib(25) in \(Int(Date().timeIntervalSince(start) * 1000)) ms")
    #if SIM_OBJC_RUNTIME
    exports()
    #endif
    finish("JavaScriptCore")
  }
}

#if SIM_OBJC_RUNTIME
@objc protocol Named: JSExport { var name: String { get set }; var size: Double { get } }
@objc protocol Pet: Named {
  var isTame: Bool { get }; var owner: String? { get }
  func add(_ whole: Int, to part: Double) -> Double
  func tell(_ value: JSValue, loud: Bool) -> String
  func write(_ text: String?, more: [String: Any]?, number: NSNumber) -> String
  func half(_ number: Float) -> Float
  func later() -> JSValue
  @objc optional func missing()
  static func make(_ name: String) -> Pet
}
final class Cat: NSObject, Pet {
  nonisolated(unsafe) static var gone = 0
  @objc var name = "Mia"; var size = 2.5, isTame = true, owner: String?; @objc let secret = 1
  func add(_ whole: Int, to part: Double) -> Double { Double(whole) + part }
  func tell(_ value: JSValue, loud: Bool) -> String { value.forProperty("word").toString() + (loud ? "!" : "") }
  func write(_ text: String?, more: [String: Any]?, number: NSNumber) -> String { "\(text ?? "none") \(more?.count ?? -1) \(number)" }
  func half(_ number: Float) -> Float { number / 2 }
  func later() -> JSValue { JSValue(newPromiseIn: JSContext.current()) { done, _ in done!.call(withArguments: [["a": 1]]) } }
  class func make(_ name: String) -> Pet { let new = Cat(); new.name = name; return new }
  deinit { Cat.gone += 1 }
}
/// Scripts see what a protocol adds to JSExport, and nothing else.
func exports() {
  do {
    let js = JSContext()!, cat = Cat(); js.setObject(cat, forKeyedSubscript: "cat" as NSString); js.setObject(Cat.self, forKeyedSubscript: "Cat" as NSString)
    func text(_ script: String) -> String { js.evaluateScript(script).toString() }
    same(text("cat.name + cat.size + cat.isTame + cat.owner + cat.secret"), "Mia2.5truenullundefined", "properties"); js.evaluateScript("cat.name = 'Tom'"); same(cat.name, "Tom", "a property set")
    same(text("cat.addTo(3, 1.5) + cat.half(5)"), "7", "numbers"); same(text("cat.tellLoud({word: 'hi'}, true)"), "hi!", "a value as it is")
    same(text("cat.writeMoreNumber(5, {a: 1}, 7)"), "5 1 7", "objects"); same(text("cat.writeMoreNumber(null, undefined, 2)"), "none -1 2", "no objects")
    same(text("typeof cat.missing + typeof cat.toString"), "undefinedfunction", "only what the class has"); same(text("Cat.make('New').name"), "New", "a method of the class")
    js.evaluateScript("var got; cat.later().then(x => { got = x.a })"); same(js.objectForKeyedSubscript("got").toInt32(), 1, "a promise")
    js.evaluateScript("cat.addTo.call({}, 1)"); check(js.exception?.toString().hasPrefix("TypeError") == true, "called on another object")
    check(js.objectForKeyedSubscript("cat").toObject() as AnyObject === cat, "the same object")
  }
  same(Cat.gone, 2, "exported objects freed")
}
#endif
