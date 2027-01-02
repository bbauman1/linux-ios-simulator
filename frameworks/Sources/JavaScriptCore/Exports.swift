import Foundation
@_implementationOnly import CJavaScript

#if _runtime(_ObjC)
import ObjectiveC

/// What a protocol adds to this one is what scripts see of an object whose class adopts that protocol.
@objc public protocol JSExport {}

// Scripts see a class's exported members through one prototype per class. Every call goes to the method itself: whole numbers and objects travel
// in one kind of register and fractions in another, each in order, so one C function type fits all methods with few enough parameters.
private typealias Whole = @convention(c) (AnyObject, Selector, Int, Int, Int, Int, Double, Double, Double, Double) -> Int
private typealias Fraction = @convention(c) (AnyObject, Selector, Int, Int, Int, Int, Double, Double, Double, Double) -> Double
@_silgen_name("_protocol_getMethodTypeEncoding") private func fullTypes(_ protocol: Protocol, _ selector: Selector, _ isRequired: Bool, _ isInstance: Bool) -> UnsafePointer<CChar>?

extension JSContext {
  /// A wrapper of the object with its exported members, or nil if it exports none.
  func exported(_ object: Any) -> OpaquePointer? {
    guard type(of: object) is AnyClass || object is AnyClass else { return nil }
    let isClass = object is AnyClass, type: AnyClass = object as? AnyClass ?? Swift.type(of: object as AnyObject)
    let key = ObjectIdentifier(isClass ? object_getClass(type)! : type)
    if prototypes[key] == nil { prototypes[key] = .some(prototype(type, isClass: isClass).map(retained)) }
    guard let prototype = prototypes[key]!.map({ JSValue(owned: js_retain(raw, $0), self) }) else { return nil }
    let value = JSValue(owned: wrapper(object), self)
    objectForKeyedSubscript("Object").invokeMethod("setPrototypeOf", withArguments: [value, prototype])
    return retained(value)
  }

  private func prototype(_ type: AnyClass, isClass: Bool) -> JSValue? {
    var found: [Protocol] = [], seen: Set<String> = [], next: AnyClass? = type
    func parents(_ list: (UnsafeMutablePointer<UInt32>) -> AutoreleasingUnsafeMutablePointer<Protocol?>?) -> [Protocol] {
      var count: UInt32 = 0; guard let all = list(&count) else { return [] }
      defer { free(UnsafeMutableRawPointer(all)) }; return (0..<Int(count)).compactMap { all[$0] }
    }
    func add(_ one: Protocol) {
      guard !protocol_isEqual(one, JSExport.self), protocol_conformsToProtocol(one, JSExport.self), seen.insert(String(cString: protocol_getName(one))).inserted else { return }
      found.append(one); parents { protocol_copyProtocolList(one, $0) }.forEach(add)
    }
    while let now = next { parents { class_copyProtocolList(now, $0) }.forEach(add); next = class_getSuperclass(now) }
    guard !found.isEmpty else { return nil }

    // Protocols from Swift don't list their properties, only the accessors. The class lists them.
    var properties: [String: (name: String, setter: String)] = [:], now: AnyClass? = isClass ? nil : type
    while let one = now {
      var count: UInt32 = 0; let all = class_copyPropertyList(one, &count); defer { free(all) }
      for i in 0..<Int(count) {
        let name = String(cString: property_getName(all![i])), parts = String(cString: property_getAttributes(all![i])!).split(separator: ",")
        let setter = parts.first { $0.hasPrefix("S") }.map { String($0.dropFirst()) } ?? "set\(name.prefix(1).uppercased())\(name.dropFirst()):"
        properties[parts.first { $0.hasPrefix("G") }.map { String($0.dropFirst()) } ?? name] = (name, setter)
      }
      now = class_getSuperclass(one)
    }
    let setters = Set(properties.values.map(\.setter))

    let members = JSValue(newObjectIn: self)!
    for one in found {
      for isRequired in [true, false] {
        var count: UInt32 = 0; let all = protocol_copyMethodDescriptionList(one, isRequired, !isClass, &count); defer { free(all) }
        for i in 0..<Int(count) {
          guard let selector = all![i].name.map(NSStringFromSelector), !setters.contains(selector), !selector.hasPrefix("init"),
                selector.contains("__JS_EXPORT_AS__") || class_respondsToSelector(isClass ? object_getClass(type) : type, all![i].name!) else { continue }
          if let property = properties[selector] {
            guard let get = call(one, selector, isRequired) else { continue }
            var descriptor: [String: Any] = ["get": get, "enumerable": true, "configurable": true]
            if let set = call(one, property.setter, isRequired) { descriptor["set"] = set }
            members.defineProperty(property.name, descriptor: descriptor); continue
          }
          // The macro JSExportAs adds an optional method that only carries the name for scripts, before the method's own one.
          if let mark = selector.range(of: "__JS_EXPORT_AS__") {
            if let call = call(one, String(selector[mark.upperBound...]), true, isClass: isClass) { members.setObject(call, forKeyedSubscript: String(selector[..<mark.lowerBound])) }
            continue
          }
          let words = selector.split(separator: ":")
          let name = words.dropFirst().reduce(String(words[0])) { $0 + $1.prefix(1).uppercased() + $1.dropFirst() }
          if let call = call(one, selector, isRequired, isClass: isClass) { members.setObject(call, forKeyedSubscript: name) }
        }
      }
    }
    return members
  }

  /// A function that calls the method on the object that a script calls it on, or nil for types that don't travel in registers alone.
  private func call(_ from: Protocol, _ name: String, _ isRequired: Bool, isClass: Bool = false) -> JSValue? {
    let selector = NSSelectorFromString(name)
    guard let types = (fullTypes(from, selector, isRequired, !isClass) ?? protocol_getMethodDescription(from, selector, isRequired, !isClass).types).map({ kinds(String(cString: $0)) }),
          types.count >= 3 else { return nil }
    let result = types[0], parameters = Array(types.dropFirst(3))
    let fractions = parameters.count { $0 == "d" || $0 == "f" }
    guard fractions <= 4, parameters.count - fractions <= 4, ([result] + parameters).allSatisfy({ "@#BcCsSiIlLqQfdv".contains($0.first!) }) else { return nil }
    var swift: [UnsafeRawPointer: [String]] = [:]
    return JSValue(owned: function { arguments in
      let context = JSContext.current()!
      guard let target = JSContext.currentThis()?.toObject() as AnyObject?, let method = isClass ? class_getMethodImplementation(object_getClass(target), selector) : class_getMethodImplementation(Swift.type(of: target), selector),
            target.responds(to: selector) else { throw Mismatch(text: "self type check failed for Objective-C instance method") }
      let place = UnsafeRawPointer(unsafeBitCast(method, to: UnsafePointer<UInt8>.self))
      if swift[place] == nil { swift[place] = parameters.contains("@") ? signature(at: place) : [] }
      let named = swift[place]!.count == parameters.count ? swift[place]! : parameters
      var wholes = [0, 0, 0, 0], parts = [0.0, 0, 0, 0], w = 0, p = 0, kept: [AnyObject] = []
      for (i, type) in parameters.enumerated() {
        let value = i < arguments.count ? arguments[i] : JSValue(undefinedIn: context)!
        switch type.first! {
        case "d": parts[p] = value.toDouble(); p += 1
        case "f": parts[p] = Double(bitPattern: UInt64(Float(value.toDouble()).bitPattern)); p += 1
        case "@", "#":
          if let object = object(value, named[i]) { kept.append(object); wholes[w] = Int(bitPattern: Unmanaged.passUnretained(object).toOpaque()) }
          w += 1
        case "B": wholes[w] = value.toBool() ? 1 : 0; w += 1
        default: let number = value.toDouble(); wholes[w] = number.isFinite ? Int(exactly: number.rounded(.towardZero)) ?? 0 : 0; w += 1
        }
      }
      return autoreleasepool { withExtendedLifetime(kept) { () -> Any? in
        if result == "d" || result == "f" {
          let found = unsafeBitCast(method, to: Fraction.self)(target, selector, wholes[0], wholes[1], wholes[2], wholes[3], parts[0], parts[1], parts[2], parts[3])
          return result == "d" ? found : Double(Float(bitPattern: UInt32(truncatingIfNeeded: found.bitPattern)))
        }
        let found = unsafeBitCast(method, to: Whole.self)(target, selector, wholes[0], wholes[1], wholes[2], wholes[3], parts[0], parts[1], parts[2], parts[3])
        switch result.first! {
        case "v": return nil
        case "@", "#": return UnsafeRawPointer(bitPattern: found).map { Unmanaged<AnyObject>.fromOpaque($0).takeUnretainedValue() } ?? NSNull()
        case "B", "C": return found & 0xff != 0   // GNUstep's BOOL is an unsigned char.
        case "c": return Int8(truncatingIfNeeded: found)
        case "s": return Int16(truncatingIfNeeded: found); case "S": return UInt16(truncatingIfNeeded: found)
        case "i": return Int32(truncatingIfNeeded: found); case "I": return UInt32(truncatingIfNeeded: found)
        case "L", "Q": return UInt(bitPattern: found)
        default: return found
        }
      } }
    }, self)
  }
}

/// `type` is a class from a method's encoding, or a type in Swift's words.
private func object(_ value: JSValue, _ type: String) -> AnyObject? {
  var type = type.trimmingCharacters(in: CharacterSet(charactersIn: "@\""))
  if type.hasPrefix("Swift.Optional<") { type = String(type.dropFirst("Swift.Optional<".count).dropLast()) }
  if type.hasSuffix("JSValue") { return value }
  if value.isUndefined || value.isNull { return nil }
  switch type {
  case "NSString", "Swift.String", "__C.NSString": return value.toString().map { $0 as NSString }
  case "NSNumber", "__C.NSNumber": return value.toNumber()
  case "NSDate", "__C.NSDate", "Foundation.Date": return value.toDate().map { $0 as NSDate }
  case "NSArray", "__C.NSArray": return value.toArray().map { $0 as NSArray }
  case "NSDictionary", "__C.NSDictionary": return value.toDictionary().map { $0 as NSDictionary }
  default: break
  }
  if type.hasPrefix("Swift.Array<") { return value.toArray().map { $0 as NSArray } }
  if type.hasPrefix("Swift.Dictionary<") { return value.toDictionary().map { $0 as NSDictionary } }
  return value.toObject().map { $0 as AnyObject }
}

@_silgen_name("swift_demangle") private func demangle(_ name: UnsafePointer<CChar>, _ length: Int, _ buffer: UnsafeMutablePointer<CChar>?, _ size: UnsafeMutablePointer<Int>?, _ flags: UInt32) -> UnsafeMutablePointer<CChar>?

/// The types of the parameters of the Swift method at an address. Encodings say only that something is an object, and a script's number must
/// not arrive as a JSValue. The method's symbol has its whole signature. Empty if there is none, as for a method from Objective-C.
private func signature(at place: UnsafeRawPointer) -> [String] {
  var info = Dl_info()
  guard dladdr(place, &info) != 0, let path = info.dli_fname, let base = info.dli_fbase,
        let file = (try? Data(contentsOf: URL(fileURLWithPath: String(cString: path)), options: .alwaysMapped)) ?? (try? Data(contentsOf: URL(fileURLWithPath: "/proc/self/exe"), options: .alwaysMapped)) else { return [] }
  let address = UInt64(UInt(bitPattern: place) - UInt(bitPattern: base))
  let text: String? = file.withUnsafeBytes { bytes in
    guard bytes.count > 64 else { return nil }
    let header = bytes.loadUnaligned(as: Elf64_Ehdr.self)
    func section(_ i: Int) -> Elf64_Shdr? {
      let at = Int(header.e_shoff) + i * Int(header.e_shentsize)
      return at + MemoryLayout<Elf64_Shdr>.size <= bytes.count ? bytes.loadUnaligned(fromByteOffset: at, as: Elf64_Shdr.self) : nil
    }
    for i in 0..<Int(header.e_shnum) {
      guard let table = section(i), table.sh_type == 2, let names = section(Int(table.sh_link)), Int(table.sh_offset + table.sh_size) <= bytes.count else { continue }
      for at in stride(from: Int(table.sh_offset), to: Int(table.sh_offset + table.sh_size), by: MemoryLayout<Elf64_Sym>.size) {
        let symbol = bytes.loadUnaligned(fromByteOffset: at, as: Elf64_Sym.self)
        guard symbol.st_value == address, symbol.st_info & 15 == 2 else { continue }
        let name = (bytes.baseAddress! + Int(names.sh_offset) + Int(symbol.st_name)).assumingMemoryBound(to: CChar.self)
        guard let words = demangle(name, strlen(name), nil, nil, 0) else { continue }
        defer { free(words) }; return String(cString: words)
      }
    }
    return nil
  }
  // "@objc App.Person.tell(_: __C.JSValue, loud: Swift.Optional<Swift.String>) -> Swift.Bool"
  guard let text, text.hasPrefix("@objc "), let start = text.firstIndex(of: "(") else { return [] }
  var found = [""], depth = 0
  for letter in text[text.index(after: start)...] {
    if "([<".contains(letter) { depth += 1 }
    if ")]>".contains(letter), !(letter == ">" && found[found.count - 1].hasSuffix("-")) { depth -= 1; if depth < 0 { break } }
    if letter == ",", depth == 0 { found.append("") } else { found[found.count - 1].append(letter) }
  }
  return found.map { one in
    var depth = 0
    for i in one.indices { if "([<".contains(one[i]) { depth += 1 } else if ")]>".contains(one[i]) { depth -= 1 } else if one[i] == ":", depth == 0 { return String(one[one.index(after: i)...].drop { $0 == " " }) } }
    return one.trimmingCharacters(in: .whitespaces)
  }
}

/// The types in a method's encoding, without the numbers and the words like const between them.
private func kinds(_ text: String) -> [String] {
  var found: [String] = [], rest = Substring(text)
  func take() -> String {
    var kind = String(rest.removeFirst())
    switch kind {
    case "^", "r", "n", "N", "o", "O", "R", "V", "A": let inner = take(); return kind == "^" ? "^" + inner : inner
    case "{", "(", "[":
      var depth = 1
      while depth > 0, let next = rest.popFirst() { kind.append(next); if "{([".contains(next) { depth += 1 } else if "})]".contains(next) { depth -= 1 } }
    case "@":
      // A block. Its own types may follow.
      if rest.first == "?" {
        rest.removeFirst(); kind = "?"
        if rest.first == "<" { var depth = 0; repeat { let next = rest.removeFirst(); depth += next == "<" ? 1 : next == ">" ? -1 : 0 } while depth > 0 && !rest.isEmpty }
      } else if rest.first == "\"" {
        repeat { kind.append(rest.removeFirst()) } while rest.first != "\"" && !rest.isEmpty
        if !rest.isEmpty { kind.append(rest.removeFirst()) }
      }
    default: break
    }
    return kind
  }
  while !rest.isEmpty {
    found.append(take())
    while let next = rest.first, next.isNumber || next == "-" || next == "+" { rest.removeFirst() }
  }
  return found
}
#else
/// Only the name: without Objective-C, the methods of an exported object are not seen by scripts. Give scripts functions instead.
public protocol JSExport {}
#endif
