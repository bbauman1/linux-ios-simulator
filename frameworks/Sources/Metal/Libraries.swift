import Dispatch
import Foundation
@_implementationOnly import CMetal

// Shaders: a library is what objc-frameworks/metal/metalc makes of .metal files, a shared object with a table of functions.

final class Library: NSObject, MTLLibrary, @unchecked Sendable {
  var label: String?
  let functions: [String: UnsafePointer<TMFunction>], functionNames: [String], installName: String?
  let type = MTLLibraryType.executable
  var device: any MTLDevice { Device.shared }

  init(path: String, name: String? = nil) throws {
    guard FileManager.default.fileExists(atPath: path) else { throw MTLLibraryError(.fileNotFound, "library not found: \(path)") }
    guard let code = dlopen(path.hasPrefix("/") ? path : "./" + path, RTLD_NOW | RTLD_LOCAL), let ask = dlsym(code, "tapsim_metal_functions") else {
      throw MTLLibraryError(.unsupported, "\(path) was not compiled by metalc. A library made by Apple's compiler can't run here. \(String(cString: dlerror() ?? strdup("")))")
    }
    var count: UInt32 = 0, all: [String: UnsafePointer<TMFunction>] = [:], names: [String] = []
    let first = unsafeBitCast(ask, to: (@convention(c) (UInt32, UnsafeMutablePointer<UInt32>) -> UnsafePointer<TMFunction>?).self)(UInt32(TMVersion), &count)
    for i in 0..<Int(count) { if let f = first.map({ $0 + i }) { let n = String(cString: f.pointee.name); all[n] = f; names.append(n) } }
    if count == 0 { NSLog("tapsim: %@ has no shaders for this version of tapsim. Build the app again.", path) }
    functions = all; functionNames = names; installName = name
  }

  func makeFunction(name: String) -> (any MTLFunction)? { functions[name].map { Function($0, self, nil, name) } }
  func makeFunction(name: String, constantValues: MTLFunctionConstantValues) throws -> any MTLFunction {
    guard let f = functions[name] else { throw MTLLibraryError(.functionNotFound, "Function \(name) was not found in the library") }
    return Function(f, self, constantValues, name)
  }
  func makeFunction(name: String, constantValues: MTLFunctionConstantValues, completionHandler: @escaping @Sendable ((any MTLFunction)?, (any Error)?) -> Void) { later(completionHandler) { try self.makeFunction(name: name, constantValues: constantValues) } }
  func makeFunction(descriptor d: MTLFunctionDescriptor) throws -> any MTLFunction {
    guard let name = d.name, let f = functions[name] else { throw MTLLibraryError(.functionNotFound, "Function \(d.name ?? "") was not found in the library") }
    return Function(f, self, d.constantValues, d.specializedName ?? name)
  }
  func makeFunction(descriptor: MTLFunctionDescriptor, completionHandler: @escaping @Sendable ((any MTLFunction)?, (any Error)?) -> Void) { later(completionHandler) { try self.makeFunction(descriptor: descriptor) } }

  /// Runs metalc on a shader's text. What was compiled before comes from a folder of the app's caches.
  static func compile(_ source: String, _ options: MTLCompileOptions?) throws -> Library {
    guard let metalc = ProcessInfo.processInfo.environment["TAPSIM_METALC"], access(metalc, R_OK) == 0 else {
      throw MTLLibraryError(.unsupported, "Shaders can't be compiled while the app runs: TAPSIM_METALC doesn't name metalc.")
    }
    let macros = (options?.preprocessorMacros ?? [:]).map { "-D\($0.key)=\($0.value)" }.sorted()
    var hash: (UInt64, UInt64) = (0xcbf2_9ce4_8422_2325, 0x9e37_79b9_7f4a_7c15)
    let made = (try? FileManager.default.attributesOfItem(atPath: metalc)[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
    for b in ([source, "\(TMVersion) \(made)"] + macros).joined(separator: "\0").utf8 { hash.0 = (hash.0 ^ UInt64(b)) &* 0x100_0000_01b3; hash.1 = (hash.1 &+ UInt64(b)) &* 0xff51_afd7_ed55_8ccd; hash.1 ^= hash.1 >> 29 }
    let folder = (FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first ?? FileManager.default.temporaryDirectory).appendingPathComponent("tapsim-metal")
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    let name = String(hash.0, radix: 16) + String(hash.1, radix: 16), out = folder.appendingPathComponent(name + ".metallib")
    if let known = try? Library(path: out.path) { return known }
    let work = folder.appendingPathComponent("\(name)-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: work) }
    let file = work.appendingPathComponent("program_source.metal"), new = work.appendingPathComponent("new.metallib"), said = work.appendingPathComponent("said")
    try source.write(to: file, atomically: false, encoding: .utf8)
    // Not Foundation's Process, which runs the main run loop while it waits.
    var files = posix_spawn_file_actions_t(), child: pid_t = 0, status: Int32 = -1
    posix_spawn_file_actions_init(&files); defer { posix_spawn_file_actions_destroy(&files) }
    for (n, path) in [(0, "/dev/null"), (1, "/dev/null"), (2, said.path)] as [(Int32, String)] { posix_spawn_file_actions_addopen(&files, n, path, n == 0 ? O_RDONLY : O_WRONLY | O_CREAT | O_TRUNC, 0o600) }
    let words = ["python3", "-I", metalc, file.path, "-o", new.path] + macros
    var arguments: [UnsafeMutablePointer<CChar>?] = words.map { strdup($0) } + [nil]
    defer { arguments.forEach { free($0) } }
    // An app's own libraries are not for the compiler.
    var settings: [UnsafeMutablePointer<CChar>?] = ProcessInfo.processInfo.environment.filter { $0.key != "LD_LIBRARY_PATH" && $0.key != "LD_PRELOAD" }.map { strdup("\($0.key)=\($0.value)") }
    if let clang = getenv("TAPSIM_CLANG").map({ String(cString: $0) }) { settings += [strdup("CLANG=\(clang)"), strdup("CLANGXX=\(clang)++")] }
    settings.append(nil)
    defer { settings.forEach { free($0) } }
    if posix_spawnp(&child, "python3", &files, nil, &arguments, &settings) == 0 { while waitpid(child, &status, 0) < 0 && errno == EINTR {} }
    guard status == 0 else {
      let text = (try? String(contentsOf: said, encoding: .utf8)) ?? ""
      throw MTLLibraryError(.compileFailure, "program_source: " + (text.isEmpty ? "metalc could not run" : text.replacingOccurrences(of: work.path + "/", with: "")))
    }
    _ = rename(new.path, out.path)
    return try Library(path: out.path)
  }
}

func later<T>(_ done: @escaping @Sendable (T?, (any Error)?) -> Void, _ make: @escaping () throws -> T) {
  let make = Unchecked(make)
  DispatchQueue.global(qos: .userInitiated).async { do { done(try make.value(), nil) } catch { done(nil, error) } }
}

public final class MTLFunctionConstantValues: NSObject, NSCopying, @unchecked Sendable {
  var byIndex: [Int: [UInt8]] = [:], byName: [String: [UInt8]] = [:]
  public override init() { super.init() }
  private static func size(_ t: MTLDataType) -> Int {
    switch t.rawValue {
    case 53...56: return Int(t.rawValue - 52)
    case 45...52: return Int((t.rawValue - 45) % 4) + 1
    case 37...44: return (Int((t.rawValue - 37) % 4) + 1) * 2
    case 16...19: return Int(t.rawValue - 15) * 2
    case 29...36: return (Int((t.rawValue - 29) % 4) + 1) * 4
    case 3...6: return Int(t.rawValue - 2) * 4
    case 81...88: return (Int((t.rawValue - 81) % 4) + 1) * 8
    default: return 4
    }
  }
  // Vectors of three take the room of four. `half` is a float in compiled shaders.
  private static func value(_ p: UnsafeRawPointer, _ t: MTLDataType) -> [UInt8] {
    var v = [UInt8](UnsafeRawBufferPointer(start: p, count: size(t)))
    if (16...19).contains(t.rawValue) {
      let halves = (0..<v.count / 2).map { p.loadUnaligned(fromByteOffset: $0 * 2, as: UInt16.self) }
      v = halves.flatMap { h in withUnsafeBytes(of: half(h)) { [UInt8]($0) } }
    }
    return v + [UInt8](repeating: 0, count: 32 - min(32, v.count))
  }
  private static func half(_ h: UInt16) -> Float {
    let sign: Float = h & 0x8000 != 0 ? -1 : 1, e = Int(h >> 10 & 31), m = Float(h & 1023)
    return e == 0 ? sign * m * 0x1p-24 : e == 31 ? (m == 0 ? sign * .infinity : .nan) : sign * Float(sign: .plus, exponent: e - 15, significand: 1 + m / 1024)
  }
  private static func stride(_ t: MTLDataType) -> Int { let n = size(t); return [3: 4, 6: 8, 12: 16, 24: 32][n] ?? n }
  public func setConstantValue(_ value: UnsafeRawPointer, type: MTLDataType, index: Int) { byIndex[index] = Self.value(value, type) }
  public func setConstantValue(_ value: UnsafeRawPointer, type: MTLDataType, withName name: String) { byName[name] = Self.value(value, type) }
  public func setConstantValues(_ values: UnsafeRawPointer, type: MTLDataType, range: Range<Int>) { for (n, i) in range.enumerated() { byIndex[i] = Self.value(values + n * Self.stride(type), type) } }
  public func reset() { byIndex = [:]; byName = [:] }
  public func copy(with zone: NSZone? = nil) -> Any { let c = MTLFunctionConstantValues(); c.byIndex = byIndex; c.byName = byName; return c }
}

final class Function: NSObject, MTLFunction, @unchecked Sendable {
  var label: String?
  let code: UnsafePointer<TMFunction>, library: Library, name: String, options: MTLFunctionOptions = []
  let constants: UnsafeMutablePointer<UnsafeRawPointer?>?  // TMConstants of them, or nil if none is set
  private var memory: [UnsafeMutableRawPointer] = []
  init(_ f: UnsafePointer<TMFunction>, _ l: Library, _ values: MTLFunctionConstantValues?, _ name: String) {
    code = f; library = l; self.name = name
    var set: [Int: [UInt8]] = [:]
    if let more = f.pointee.more, let v = values {
      for i in 0..<more.pointee.constantCount {
        let c = more.pointee.constants[Int(i)]
        if let b = v.byName[String(cString: c.name)] ?? v.byIndex[Int(c.index)] { set[Int(tm_constant_slot(more, i))] = b }
      }
    }
    if set.isEmpty { constants = nil } else {
      constants = .allocate(capacity: Int(TMConstants))
      constants!.initialize(repeating: nil, count: Int(TMConstants))
      for (i, b) in set where i >= 0 && i < Int(TMConstants) {
        let p = UnsafeMutableRawPointer.allocate(byteCount: 32, alignment: 16)
        b.withUnsafeBytes { p.copyMemory(from: $0.baseAddress!, byteCount: min(32, $0.count)) }
        memory.append(p); constants![i] = UnsafeRawPointer(p)
      }
    }
  }
  deinit { memory.forEach { $0.deallocate() }; constants?.deallocate() }
  var device: any MTLDevice { Device.shared }
  var functionType: MTLFunctionType { MTLFunctionType(rawValue: UInt(code.pointee.kind)) ?? .visible }
  var patchType: MTLPatchType { MTLPatchType(rawValue: UInt(more?.patch ?? 0)) ?? .none }
  var patchControlPointCount: Int { Int(more?.points ?? 0) }
  var more: TMReflection? { code.pointee.more?.pointee }
  func attributes<T: MTLAttribute>(_: T.Type) -> [T]? {
    guard functionType == .vertex || functionType == .kernel, let m = more else { return nil }
    return (0..<Int(m.attributeCount)).map { let a = m.attributes[$0]; return T(String(cString: a.name), Int(a.index), MTLDataType(rawValue: UInt(a.type)) ?? .none) }
  }
  var vertexAttributes: [MTLVertexAttribute]? { attributes(MTLVertexAttribute.self) }
  var stageInputAttributes: [MTLAttribute]? { attributes(MTLAttribute.self) }
  var functionConstantsDictionary: [String: MTLFunctionConstant] {
    guard let m = more else { return [:] }
    return Dictionary((0..<Int(m.constantCount)).map { let c = m.constants[$0], n = String(cString: c.name); return (n, MTLFunctionConstant(n, MTLDataType(rawValue: UInt(c.type)) ?? .none, Int(c.index))) }) { a, _ in a }
  }
  /// What it takes, for reflection
  var arguments: [Argument] { guard let m = more else { return [] }; return (0..<Int(m.parameterCount)).map { Argument(m.parameters[$0]) } }
  func makeArgumentEncoder(bufferIndex: Int) -> any MTLArgumentEncoder {
    guard let m = more, let p = (0..<Int(m.parameterCount)).map({ m.parameters[$0] }).first(where: { $0.kind == TMTakesBuffer && Int($0.index) == bufferIndex }) else {
      fatalError("\(name) has no buffer argument at \(bufferIndex)")
    }
    return ArgumentEncoder(p.what)
  }
  func makeArgumentEncoder(bufferIndex: Int, reflection: UnsafeMutablePointer<MTLAutoreleasedArgument?>?) -> any MTLArgumentEncoder {
    reflection?.pointee = arguments.first { $0.type == .buffer && $0.index == bufferIndex }.map(MTLArgument.init)
    return makeArgumentEncoder(bufferIndex: bufferIndex)
  }
}

// Reflection

open class MTLAttribute: NSObject {
  public let name: String, attributeIndex: Int, attributeType: MTLDataType
  required public init(_ n: String, _ i: Int, _ t: MTLDataType) { name = n; attributeIndex = i; attributeType = t }
  open var isActive: Bool { true }
  open var isPatchData: Bool { false }
  open var isPatchControlPointData: Bool { false }
}
public final class MTLVertexAttribute: MTLAttribute {}
public final class MTLFunctionConstant: NSObject {
  public let name: String, type: MTLDataType, index: Int
  init(_ n: String, _ t: MTLDataType, _ i: Int) { name = n; type = t; index = i }
  public var required: Bool { false }
}
open class MTLType: NSObject, @unchecked Sendable {
  public let dataType: MTLDataType
  init(_ t: MTLDataType) { dataType = t }
}
public final class MTLStructType: MTLType, @unchecked Sendable {
  public let members: [MTLStructMember]
  init(_ f: UnsafePointer<TMField>?, _ n: UInt32) {
    var id = 0
    members = (0..<Int(n)).map { i in
      let field = f![i], at = field.id >= 0 ? Int(field.id) : id
      id = at + max(1, Int(field.count))
      return MTLStructMember(field, at)
    }
    super.init(.struct)
  }
  public func memberByName(_ name: String) -> MTLStructMember? { members.first { $0.name == name } }
}
public final class MTLStructMember: NSObject, @unchecked Sendable {
  let field: TMField
  public let argumentIndex: Int
  init(_ f: TMField, _ i: Int) { field = f; argumentIndex = i }
  public var name: String { String(cString: field.name) }
  public var offset: Int { Int(field.offset) }
  public var dataType: MTLDataType { field.count > 0 ? .array : field.element }
  public func structType() -> MTLStructType? { dataType == .struct ? MTLStructType(field.fields, field.fieldCount) : nil }
  public func arrayType() -> MTLArrayType? { field.count > 0 ? MTLArrayType(field) : nil }
  public func pointerType() -> MTLPointerType? { dataType == .pointer ? MTLPointerType(field) : nil }
  public func tensorReferenceType() -> MTLTensorReferenceType? { nil }
  public func textureReferenceType() -> MTLTextureReferenceType? { dataType == .texture ? MTLTextureReferenceType(field) : nil }
}
public final class MTLArrayType: MTLType, @unchecked Sendable {
  let field: TMField
  init(_ f: TMField) { field = f; super.init(.array) }
  public var arrayLength: Int { Int(field.count) }
  public var elementType: MTLDataType { field.element }
  public var stride: Int { Int(field.stride) }
  public var argumentIndexStride: Int { 1 }
  public func element() -> MTLArrayType? { nil }
  public func elementStructType() -> MTLStructType? { elementType == .struct ? MTLStructType(field.fields, field.fieldCount) : nil }
  public func elementPointerType() -> MTLPointerType? { elementType == .pointer ? MTLPointerType(field) : nil }
  public func elementTensorReferenceType() -> MTLTensorReferenceType? { nil }
  public func elementTextureReferenceType() -> MTLTextureReferenceType? { elementType == .texture ? MTLTextureReferenceType(field) : nil }
}
public final class MTLPointerType: MTLType, @unchecked Sendable {
  let field: TMField
  init(_ f: TMField) { field = f; super.init(.pointer) }
  public var elementType: MTLDataType { field.data }
  public var access: MTLBindingAccess { MTLBindingAccess(rawValue: UInt(field.access)) ?? .readOnly }
  public var alignment: Int { Int(field.align) }
  public var dataSize: Int { Int(field.size) }
  public var elementIsArgumentBuffer: Bool { field.holdsResources }
  public func elementStructType() -> MTLStructType? { elementType == .struct ? MTLStructType(field.fields, field.fieldCount) : nil }
  public func elementArrayType() -> MTLArrayType? { nil }
}
public final class MTLTextureReferenceType: MTLType, @unchecked Sendable {
  let field: TMField
  init(_ f: TMField) { field = f; super.init(.texture) }
  public var textureType: MTLTextureType { MTLTextureType(rawValue: UInt(field.textureType)) ?? .type2D }
  public var textureDataType: MTLDataType { MTLDataType(rawValue: UInt(field.textureData)) ?? .float }
  public var access: MTLBindingAccess { MTLBindingAccess(rawValue: UInt(field.access)) ?? .readOnly }
  public var isDepthTexture: Bool { field.isDepth != 0 }
}
extension TMField {
  var data: MTLDataType { MTLDataType(rawValue: UInt(type)) ?? .none }
  var element: MTLDataType { isPointer != 0 ? .pointer : data }
  var holdsResources: Bool { (0..<Int(fieldCount)).contains { let f = fields[$0]; return [.pointer, .texture, .sampler].contains(f.element) || (f.element == .struct && f.holdsResources) } }
}
final class Argument: NSObject, MTLBufferBinding, MTLTextureBinding, MTLThreadgroupBinding, @unchecked Sendable {
  let about: TMParameter
  init(_ p: TMParameter) { about = p }
  var name: String { String(cString: about.what.name) }
  var type: MTLBindingType { MTLBindingType(rawValue: Int(about.kind)) ?? .buffer }
  var index: Int { Int(about.index) }
  var isUsed: Bool { true }
  var isArgument: Bool { true }
  var access: MTLBindingAccess { MTLBindingAccess(rawValue: UInt(about.what.access)) ?? .readOnly }
  var bufferAlignment: Int { Int(about.what.align) }
  var bufferDataSize: Int { Int(about.what.size) }
  var bufferDataType: MTLDataType { about.what.data }
  var bufferStructType: MTLStructType? { bufferDataType == .struct ? MTLStructType(about.what.fields, about.what.fieldCount) : nil }
  var bufferPointerType: MTLPointerType? { MTLPointerType(about.what) }
  var textureType: MTLTextureType { MTLTextureType(rawValue: UInt(about.what.textureType)) ?? .type2D }
  var textureDataType: MTLDataType { MTLDataType(rawValue: UInt(about.what.textureData)) ?? .float }
  var isDepthTexture: Bool { about.what.isDepth != 0 }
  var arrayLength: Int { max(1, Int(about.what.count)) }
  var threadgroupMemoryAlignment: Int { bufferAlignment }
  var threadgroupMemoryDataSize: Int { bufferDataSize }
}
public final class MTLArgument: NSObject {
  let a: Argument
  init(_ a: Argument) { self.a = a }
  public var name: String { a.name }
  public var type: MTLArgumentType { MTLArgumentType(rawValue: UInt(a.type.rawValue)) ?? .buffer }
  public var access: MTLBindingAccess { a.access }
  public var index: Int { a.index }
  public var isActive: Bool { true }
  public var bufferAlignment: Int { a.bufferAlignment }
  public var bufferDataSize: Int { a.bufferDataSize }
  public var bufferDataType: MTLDataType { a.bufferDataType }
  public var bufferStructType: MTLStructType? { a.bufferStructType }
  public var bufferPointerType: MTLPointerType? { a.bufferPointerType }
  public var textureType: MTLTextureType { a.textureType }
  public var textureDataType: MTLDataType { a.textureDataType }
  public var isDepthTexture: Bool { a.isDepthTexture }
  public var arrayLength: Int { a.arrayLength }
  public var threadgroupMemoryAlignment: Int { a.bufferAlignment }
  public var threadgroupMemoryDataSize: Int { a.bufferDataSize }
}
public final class MTLRenderPipelineReflection: NSObject, @unchecked Sendable {
  let vertex: [Argument], fragment: [Argument]
  init(_ v: Function?, _ f: Function?) { vertex = v?.arguments ?? []; fragment = f?.arguments ?? [] }
  public var vertexBindings: [any MTLBinding] { vertex }
  public var fragmentBindings: [any MTLBinding] { fragment }
  public var tileBindings: [any MTLBinding] { [] }
  public var objectBindings: [any MTLBinding] { [] }
  public var meshBindings: [any MTLBinding] { [] }
  public var vertexArguments: [MTLArgument]? { vertex.map(MTLArgument.init) }
  public var fragmentArguments: [MTLArgument]? { fragment.map(MTLArgument.init) }
  public var tileArguments: [MTLArgument]? { nil }
}
public final class MTLComputePipelineReflection: NSObject, @unchecked Sendable {
  let all: [Argument]
  init(_ f: Function?) { all = f?.arguments ?? [] }
  public var bindings: [any MTLBinding] { all }
  public var arguments: [MTLArgument] { all.map(MTLArgument.init) }
}

/// Writes resources into a buffer, laid out as the shader's struct
final class ArgumentEncoder: NSObject, MTLArgumentEncoder {
  var label: String?
  private struct Place { var offset, stride, count: Int; var field: TMField? }
  private var places: [(id: Int, Place)] = []
  let encodedLength: Int, alignment: Int
  private var target: UnsafeMutableRawPointer?, held: AnyObject?
  init(_ f: TMField) {
    encodedLength = Int(f.size); alignment = max(8, Int(f.align))
    super.init()
    if f.fieldCount > 0 { var id = 0; add(f.fields, f.fieldCount, 0, &id) } else { places = [(0, Place(offset: 0, stride: 8, count: 1 << 20, field: nil))] }
  }
  init(_ all: [MTLArgumentDescriptor]) {
    var at = 0
    for d in all.sorted(by: { $0.index < $1.index }) {
      let n = max(1, d.arrayLength), resource = [.pointer, .texture, .sampler].contains(d.dataType), size = resource ? 8 : 16
      at = (at + size - 1) / size * size
      places.append((d.index, Place(offset: at, stride: size, count: n, field: nil)))
      at += size * n
    }
    encodedLength = (at + 15) & ~15; alignment = 16
  }
  private func add(_ fields: UnsafePointer<TMField>, _ n: UInt32, _ base: Int, _ id: inout Int) {
    for i in 0..<Int(n) {
      let f = fields[i]
      if f.id >= 0 { id = Int(f.id) }
      let count = max(1, Int(f.count)), stride = f.count > 0 ? Int(f.stride) : Int(f.size)
      if f.element == .struct { for k in 0..<count { add(f.fields, f.fieldCount, base + Int(f.offset) + k * stride, &id) }; continue }
      places.append((id, Place(offset: base + Int(f.offset), stride: stride, count: count, field: f)))
      id += count
    }
  }
  private func find(_ index: Int) -> (at: UnsafeMutableRawPointer, Place)? {
    guard let target, let (id, p) = places.last(where: { $0.id <= index && index < $0.id + $0.1.count }) else { return nil }
    return (target + p.offset + (index - id) * p.stride, p)
  }
  func put(_ v: UInt64, _ index: Int) { find(index)?.at.storeBytes(of: v, as: UInt64.self) }
  var device: any MTLDevice { Device.shared }
  func setArgumentBuffer(_ b: (any MTLBuffer)?, offset: Int) { target = b.map { $0.contents() + offset }; held = b }
  func setArgumentBuffer(_ b: (any MTLBuffer)?, startOffset: Int, arrayElement: Int) { setArgumentBuffer(b, offset: startOffset + arrayElement * encodedLength) }
  func setBuffer(_ b: (any MTLBuffer)?, offset: Int, index: Int) { put(b.map { $0.gpuAddress + UInt64(offset) } ?? 0, index) }
  func setBuffers(_ b: [(any MTLBuffer)?], offsets: [Int], range: Range<Int>) { for (k, i) in range.enumerated() { setBuffer(b[k], offset: offsets[k], index: i) } }
  func setTexture(_ t: (any MTLTexture)?, index: Int) { put(t?.gpuResourceID._impl ?? 0, index) }
  func setTextures(_ t: [(any MTLTexture)?], range: Range<Int>) { for (k, i) in range.enumerated() { setTexture(t[k], index: i) } }
  func setSamplerState(_ s: (any MTLSamplerState)?, index: Int) { put(s?.gpuResourceID._impl ?? 0, index) }
  func setSamplerStates(_ s: [(any MTLSamplerState)?], range: Range<Int>) { for (k, i) in range.enumerated() { setSamplerState(s[k], index: i) } }
  func constantData(at index: Int) -> UnsafeMutableRawPointer {
    guard let p = find(index) else { fatalError("No constant at \(index) of this argument buffer") }
    return p.at
  }
  func makeArgumentEncoderForBuffer(atIndex index: Int) -> (any MTLArgumentEncoder)? { find(index)?.1.field.map(ArgumentEncoder.init) }
}
