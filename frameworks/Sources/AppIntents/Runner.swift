import Foundation
import FoundationAdditions
import Synchronization
#if canImport(Glibc)
import Glibc
#endif

// Shortcuts and Siri, for a program: which intents and shortcuts the app has, and running one by name or by what a person would say.
// tapsim_shortcuts_list and tapsim_shortcuts_run at the end are what `tapsim` calls.

// MARK: Finding them
/// What the Swift runtime knows about one loaded library. Only the parts read here are named.
private struct MetadataSections {
  var version: UInt, base: UnsafeRawPointer?, unused0: UnsafeRawPointer?, unused1: UnsafeRawPointer?
  var protocols: (UInt, UInt), conformances: (UInt, UInt)
}
@_silgen_name("swift_enumerateAllMetadataSections")
private func enumerateSections(_ body: @convention(c) (UnsafeRawPointer, UnsafeMutableRawPointer) -> Bool, _ context: UnsafeMutableRawPointer)

/// The address a relative pointer leads to. An odd one leads to a pointer.
private func follow(_ field: UnsafeRawPointer) -> UnsafeRawPointer? {
  let offset = field.loadUnaligned(as: Int32.self)
  if offset == 0 { return nil }
  let target = field + Int(offset & ~1)
  return offset & 1 == 0 ? target : target.loadUnaligned(as: UnsafeRawPointer?.self)
}

/// The types that say they conform to a protocol, in every loaded library. Generic ones are left out.
private func types(conformingTo symbol: String) -> [Any.Type] {
  guard let wanted = dlsym(nil, symbol).map({ UnsafeRawPointer($0) }) else { return [] }
  final class Found { var ranges: [(UInt, UInt)] = [] }
  let found = Found()
  enumerateSections({ sections, context in
    Unmanaged<Found>.fromOpaque(context).takeUnretainedValue().ranges.append(sections.load(as: MetadataSections.self).conformances); return true
  }, Unmanaged.passUnretained(found).toOpaque())
  var result: [Any.Type] = [], seen = Set<UnsafeRawPointer>()
  for (start, length) in found.ranges where start != 0 {
    for at in stride(from: start, to: start + length, by: 4) {
      guard let record = UnsafeRawPointer(bitPattern: at), let conformance = follow(record), follow(conformance) == wanted else { continue }
      let kind = conformance.load(fromByteOffset: 12, as: UInt32.self) >> 3 & 7, reference = conformance + 4
      guard kind < 2 else { continue }
      let direct = reference + Int(reference.load(as: Int32.self))
      let descriptor = kind == 0 ? direct : direct.load(as: UnsafeRawPointer.self)
      guard descriptor.load(as: UInt32.self) & 0x80 == 0, seen.insert(descriptor).inserted, let access = follow(descriptor + 12) else { continue }
      typealias Access = @convention(thin) (Int) -> (UnsafeRawPointer, Int)
      result.append(unsafeBitCast(unsafeBitCast(access, to: Access.self)(0).0, to: Any.Type.self))
    }
  }
  return result
}

/// Every shortcut the app declares, in the order it declares them.
public func _appShortcuts() -> [AppShortcut] { types(conformingTo: "$s10AppIntents0A17ShortcutsProviderMp").compactMap { $0 as? any AppShortcutsProvider.Type }.flatMap { $0.appShortcuts } }

/// Every intent of the app that Shortcuts would show, by name.
public func _appIntents() -> [any AppIntent.Type] {
  // A type that adopts a protocol built on AppIntent also has its own record for AppIntent, so one name is enough.
  return types(conformingTo: "$s10AppIntents0A6IntentMp").compactMap { $0 as? any AppIntent.Type }.filter { $0.isDiscoverable && !String(reflecting: $0).hasPrefix("AppIntents.") }.sorted { "\($0)" < "\($1)" }
}

func _entityTypes() -> [any AppEntity.Type] { types(conformingTo: "$s10AppIntents0A6EntityMp").compactMap { $0 as? any AppEntity.Type } }

// MARK: Filling in parameters
/// A parameter of any type, filled in from what a person typed or said.
protocol _FillableParameter: AnyObject {
  var _title: String? { get }
  var _isMissing: Bool { get }
  var _typeName: String { get }
  func _fill(from text: String) async throws
  func _choices() async -> [String]
}
extension IntentParameter: _FillableParameter {
  var _title: String? { title.map { String(localized: $0) } }
  var _isMissing: Bool { !_hasValue && !(Value.self is any ExpressibleByNilLiteral.Type) }
  var _typeName: String { "\(Value.self)".replacing("Optional<", with: "").replacing(">", with: "") }
  func _fill(from text: String) async throws {
    guard let value = try await makeValue(Value.self, from: text, offered: { try await self._offered() }) as? Value else { throw _ShortcutProblem("\"\(text)\" is not a value for \(_title ?? "the parameter") (\(_typeName))") }
    wrappedValue = value
  }
  func _choices() async -> [String] {
    if let offered = try? await _offered() { return items(in: offered).map(title(of:)) }
    return await choices(of: Value.self)
  }
}
/// Why a shortcut couldn't run, in words for the person who asked.
public struct _ShortcutProblem: Error, CustomStringConvertible { public let description: String; init(_ text: String) { description = text } }

private protocol AnyOptional { static var wrapped: Any.Type { get } }
extension Optional: AnyOptional { static var wrapped: Any.Type { Wrapped.self } }
private protocol AnyList { static var element: Any.Type { get }; static func make(_ items: [Any]) -> Any? }
extension Array: AnyList { static var element: Any.Type { Element.self }; static func make(_ items: [Any]) -> Any? { let typed = items.compactMap { $0 as? Element }; return typed.count == items.count ? typed : nil } }

private protocol AnyItemCollection { var anyItems: [Any] { get } }
extension IntentItemCollection: AnyItemCollection { var anyItems: [Any] { items } }

private func items(in offered: Any) -> [Any] {
  if let list = offered as? [Any] { return list }
  return (offered as? any AnyItemCollection)?.anyItems ?? []
}
private func title(of value: Any) -> String { (value as? any InstanceDisplayRepresentable).map { String(localized: $0.displayRepresentation.title) } ?? "\(value)" }
private func names(of value: Any) -> [String] {
  guard let shown = (value as? any InstanceDisplayRepresentable)?.displayRepresentation else { return ["\(value)"] }
  return [String(localized: shown.title)] + shown.synonyms.map { String(localized: $0) }
}
private func same(_ a: String, _ b: String) -> Bool { a.compare(b, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }

private func allCases<E: AppEnum>(_ type: E.Type) -> [Any] { type.allCases.map { $0 } }
private func suggestions<E: AppEntity>(_ type: E.Type) async -> [Any] { (try? await type.defaultQuery.suggestedEntities()).map(items(in:)) ?? [] }
private func choices(of type: Any.Type) async -> [String] {
  let type = (type as? any AnyOptional.Type)?.wrapped ?? type, inner = (type as? any AnyList.Type)?.element ?? type
  if let type = inner as? any AppEnum.Type { return allCases(type).map(title(of:)) }
  if let type = inner as? any AppEntity.Type { return await suggestions(type).map(title(of:)) }
  return inner == Bool.self ? ["true", "false"] : []
}
private func enumCase<E: AppEnum>(_ type: E.Type, _ text: String) -> Any? { type.allCases.first { same("\($0.rawValue)", text) || names(of: $0).contains { same($0, text) } } }
/// By its identifier, by a search, or by the name of something the app suggests.
private func entity<E: AppEntity>(_ type: E.Type, _ text: String) async throws -> Any? {
  let query = type.defaultQuery
  func find<Q: EntityQuery>(_ query: Q) async throws -> Any? {
    if let id = (Q.Entity.ID.self as? any EntityIdentifierConvertible.Type)?.entityIdentifier(for: text) as? Q.Entity.ID, let found = try? await query.entities(for: [id]).first { return found }
    if let search = query as? any EntityStringQuery { func matching<S: EntityStringQuery>(_ search: S) async throws -> Any? { items(in: try await search.entities(matching: text)).first }; if let found = try await matching(search) { return found } }
    return items(in: try await query.suggestedEntities()).first { names(of: $0).contains { same($0, text) } }
  }
  return try await find(query)
}
private func makeValue(_ type: Any.Type, from text: String, offered: () async throws -> Any?) async throws -> Any? {
  if let type = type as? any AnyOptional.Type { return try await makeValue(type.wrapped, from: text, offered: offered) }
  if let type = type as? any AnyList.Type {
    var parts: [Any] = []
    for part in text.split(separator: ",") { guard let value = try await makeValue(type.element, from: part.trimmingCharacters(in: .whitespaces), offered: offered) else { return nil }; parts.append(value) }
    return type.make(parts)
  }
  if let list = try await offered() { if let match = items(in: list).first(where: { names(of: $0).contains { same($0, text) } }) { return match } }
  if let type = type as? any AppEnum.Type { return enumCase(type, text) }
  if let type = type as? any AppEntity.Type { return try await entity(type, text) }
  switch type {
  case is String.Type: return text
  case is AttributedString.Type: return AttributedString(text)
  case is Bool.Type: return ["true", "yes", "on", "1"].contains(text.lowercased()) ? true : ["false", "no", "off", "0"].contains(text.lowercased()) ? false : nil
  case is Int.Type: return Int(text)
  case is Double.Type: return Double(text)
  case is Decimal.Type: return Decimal(string: text)
  case is URL.Type: return URL(string: text)
  case is Date.Type: return (try? Date(text, strategy: .iso8601)) ?? (try? Date(text, strategy: .iso8601.year().month().day()))
  case is IntentFile.Type: return FileManager.default.fileExists(atPath: text) ? IntentFile(fileURL: URL(fileURLWithPath: text)) : nil
  default: return nil
  }
}

private func parameters(of intent: any AppIntent) -> [(name: String, parameter: any _FillableParameter)] {
  Mirror(reflecting: intent).children.compactMap { child in
    guard let label = child.label, let parameter = child.value as? any _FillableParameter else { return nil }
    return (label.hasPrefix("_") ? String(label.dropFirst()) : label, parameter)
  }
}

// MARK: Running them
extension AppShortcut {
  /// The values in what was said, when it fits one of the phrases. A phrase with a parameter fits any text in that place.
  fileprivate func match(_ said: String) -> [(parameter: (any AppIntent) -> (any _FillableParameter)?, text: String)]? {
    let said = Self.plain(said)
    for phrase in _pieces {
      var rest = Substring(said), found: [((any AppIntent) -> (any _FillableParameter)?, String)] = [], open: ((any AppIntent) -> (any _FillableParameter)?)?, fits = true
      for piece in phrase {
        switch piece {
        case .text(let text):
          let text = Self.plain(text); if text.isEmpty { continue }
          guard let range = open == nil ? rest.range(of: text, options: .anchored) : rest.range(of: text) else { fits = false; break }
          if let reader = open { found.append((reader, rest[..<range.lowerBound].trimmingCharacters(in: .whitespaces))); open = nil }
          rest = rest[range.upperBound...].drop { $0 == " " }
        case .parameter(let reader): open = reader
        }
        if !fits { break }
      }
      if let reader = open { found.append((reader, rest.trimmingCharacters(in: .whitespaces))); rest = "" }
      if fits, rest.isEmpty, !found.contains(where: { $0.1.isEmpty }) { return found }
    }
    return nil
  }
  private static func plain(_ text: String) -> String {
    text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).filter { $0.isLetter || $0.isNumber || $0 == " " }.split(separator: " ").joined(separator: " ")
  }
}

/// Runs an intent by its type's name, its title or a shortcut's phrase. Gives what it says and returns.
public func _runShortcut(_ name: String, values: [String: String] = [:]) async throws -> (dialog: String?, value: String?) {
  let shortcuts = _appShortcuts(), types = _appIntents()
  var intent: (any AppIntent)?
  for shortcut in shortcuts {
    guard let said = shortcut.match(name) else { continue }
    for (reader, text) in said { try await reader(shortcut._intent)?._fill(from: text) }
    intent = shortcut._intent; break
  }
  func called(_ type: any AppIntent.Type) -> [String] { ["\(type)", type.persistentIdentifier, String(localized: type.title)] }
  if intent == nil, let type = types.first(where: { called($0).contains { same($0, name) } }) { intent = type.init() }
  if intent == nil { intent = shortcuts.first { shortcut in shortcut._shortTitle.map { same(String(localized: $0), name) } ?? false }?._intent }
  guard let intent else { throw _ShortcutProblem("the app has no shortcut or intent called \"\(name)\"") }
  let all = parameters(of: intent)
  for (key, text) in values {
    guard let parameter = all.first(where: { same($0.name, key) || same($0.parameter._title ?? $0.name, key) })?.parameter else { throw _ShortcutProblem("\(type(of: intent)) has no parameter called \"\(key)\". It has: \(all.map(\.name).joined(separator: ", "))") }
    try await parameter._fill(from: text)
  }
  if let missing = all.first(where: { $0.parameter._isMissing }) {
    let choices = await missing.parameter._choices()
    throw _ShortcutProblem("\(type(of: intent)) needs a value for \"\(missing.name)\" (\(missing.parameter._typeName))" + (choices.isEmpty ? "" : ". Choices: \(choices.prefix(20).joined(separator: ", "))"))
  }
  return try await finish(intent)
}
private func value<R: IntentResult>(of result: R) -> Any? { result.value }
/// What the views on the screen do for an intent before it runs: SwiftUI's onAppIntentExecution.
@MainActor public enum _IntentWatchers {
  private static var all: [(id: ObjectIdentifier, action: (any AppIntent) -> Void)] = []
  public static func add(_ owner: AnyObject, _ action: @escaping (any AppIntent) -> Void) { all.append((ObjectIdentifier(owner), action)) }
  public static func remove(_ owner: ObjectIdentifier) { all.removeAll { $0.id == owner } }
  public static func willRun(_ intent: any AppIntent) { for one in all { one.action(intent) } }
}
private func finish(_ intent: some AppIntent) async throws -> (dialog: String?, value: String?) {
  await _IntentWatchers.willRun(intent)
  let result: any IntentResult
  do { result = try await _IntentProgress.$running.withValue(Progress(totalUnitCount: 0)) { try await intent.perform() } } catch let error as AppIntentError {
    guard let next = error.next else { if let said = error.dialog { throw _ShortcutProblem(String(localized: said.full)) }; throw error }
    try await next(); return (error.dialog.map { String(localized: $0.full) }, nil)
  }
  let said = (result as? any ProvidesDialog)?.dialog.map { String(localized: $0.full) }, value = value(of: result).map(title(of:))
  if let next = Mirror(reflecting: result).descendant("opensIntent") as? any AppIntent { let last = try await finish(next); return (last.dialog ?? said, last.value ?? value) }
  return (said, value)
}

/// What the app offers, as JSON: {"shortcuts": [...], "intents": [...]}.
public func _shortcutList() async -> String {
  func text(_ resource: LocalizedStringResource?) -> Any { resource.map { String(localized: $0) } ?? NSNull() }
  let shortcuts: [[String: Any]] = _appShortcuts().map { ["intent": "\(type(of: $0._intent))", "title": text($0._shortTitle), "phrases": $0._phrases, "symbol": $0._systemImageName ?? NSNull()] }
  var intents: [[String: Any]] = []
  for type in _appIntents() {
    var fields: [[String: Any]] = []
    for (name, parameter) in parameters(of: type.init()) { fields.append(["name": name, "title": parameter._title ?? NSNull(), "type": parameter._typeName, "required": parameter._isMissing, "choices": Array(await parameter._choices().prefix(50))]) }
    intents.append(["name": "\(type)", "title": text(type.title), "description": text(type.description?.descriptionText), "parameters": fields])
  }
  return (try? JSONSerialization.data(withJSONObject: ["shortcuts": shortcuts, "intents": intents], options: [.sortedKeys, .withoutEscapingSlashes])).map { String(decoding: $0, as: UTF8.self) } ?? "{}"
}

/// Calls back once, on any thread, with JSON that the callback has to copy.
@_cdecl("tapsim_shortcuts_list") public func _listShortcuts(_ context: UnsafeMutableRawPointer?, _ done: @escaping @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>) -> Void) {
  nonisolated(unsafe) let context = context
  Task { let list = await _shortcutList(); list.withCString { done(context, $0) } }
}
/// `request` is {"name": "...", "values": {"parameter": "text"}}. Calls back once with {"dialog", "value"} or {"error"}.
@_cdecl("tapsim_shortcuts_run") public func _runShortcut(_ request: UnsafePointer<CChar>, _ context: UnsafeMutableRawPointer?, _ done: @escaping @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>) -> Void) {
  struct Request: Decodable { let name: String, values: [String: String]? }
  let data = Data(String(cString: request).utf8)
  nonisolated(unsafe) let context = context
  Task {
    var answer: [String: String] = [:]
    do {
      let request = try JSONDecoder().decode(Request.self, from: data), result = try await _runShortcut(request.name, values: request.values ?? [:])
      answer["dialog"] = result.dialog; answer["value"] = result.value
    } catch let problem as _ShortcutProblem { answer["error"] = problem.description
    } catch { answer["error"] = (error as? any LocalizedError)?.errorDescription ?? "\(error)" }
    ((try? JSONEncoder().encode(answer)).map { String(decoding: $0, as: UTF8.self) } ?? "{}").withCString { done(context, $0) }
  }
}
