@_exported import Foundation
import FoundationAdditions
@_exported import UniformTypeIdentifiers

/// A type that can be dragged, shared and pasted, in the forms that its representation lists.
@preconcurrency public protocol Transferable: Sendable {
  associatedtype Representation: TransferRepresentation
  @TransferRepresentationBuilder<Self> static var transferRepresentation: Representation { get }
}
/// One way or several ways to write a value down and read it back. The first one is the best.
public protocol TransferRepresentation<Item>: Sendable {
  associatedtype Item: Transferable
  associatedtype Body: TransferRepresentation
  var body: Body { get }
  /// Not in Apple's API: the forms that this comes down to.
  var _forms: [_TransferForm<Item>] { get }
}
extension TransferRepresentation where Body.Item == Item { public var _forms: [_TransferForm<Item>] { body._forms } }
extension Never: Transferable, TransferRepresentation {
  public typealias Item = Never
  public static var transferRepresentation: Never { fatalError("Never has no values") }
  public var body: Never { fatalError("Never has no values") }
  public var _forms: [_TransferForm<Never>] { [] }
}

public enum _TransferContent: Sendable { case data(Data), file(URL, isOriginal: Bool) }
public struct _TransferForm<Item: Transferable>: Sendable {
  public let type: UTType
  init(type: UTType, export: (@Sendable (Item) async throws -> _TransferContent)? = nil, import: (@Sendable (_TransferContent) async throws -> Item)? = nil) { (self.type, self.export, self.import) = (type, export, `import`) }
  public var export: (@Sendable (Item) async throws -> _TransferContent)?
  public var `import`: (@Sendable (_TransferContent) async throws -> Item)?
  public var condition: @Sendable (Item) -> Bool = { _ in true }
  public var fileName: (@Sendable (Item) -> String?)?
}
enum TransferError: LocalizedError {
  case noForm(String), unreadable(String)
  var errorDescription: String? {
    switch self {
    case .noForm(let type): "\(type) has no form that fits"
    case .unreadable(let type): "The data is not a \(type)"
    }
  }
}
extension _TransferContent {
  var data: Data { get throws { switch self { case .data(let data): data; case .file(let url, _): try Data(contentsOf: url) } } }
}

@resultBuilder
public struct TransferRepresentationBuilder<Item: Transferable> {
  public static func buildExpression<Content: TransferRepresentation>(_ content: Content) -> Content where Content.Item == Item { content }
  public static func buildPartialBlock<Content: TransferRepresentation>(first content: Content) -> Content where Content.Item == Item { content }
  public static func buildPartialBlock<A: TransferRepresentation, B: TransferRepresentation>(accumulated: A, next: B) -> TupleTransferRepresentation<Item, (A, B)> where A.Item == Item, B.Item == Item {
    TupleTransferRepresentation(_forms: accumulated._forms + next._forms)
  }
}
public struct TupleTransferRepresentation<Item: Transferable, Value>: TransferRepresentation {
  public typealias Body = Never
  public let _forms: [_TransferForm<Item>]
  public var body: Never { fatalError("has no body") }
}

public struct DataRepresentation<Item: Transferable>: TransferRepresentation {
  public typealias Body = Never
  public let _forms: [_TransferForm<Item>]
  public var body: Never { fatalError("has no body") }
  private init(_ type: UTType, _ exporting: (@Sendable (Item) async throws -> Data)?, _ importing: (@Sendable (Data) async throws -> Item)?) {
    var form = _TransferForm<Item>(type: type)
    if let exporting { form.export = { .data(try await exporting($0)) } }
    if let importing { form.import = { try await importing($0.data) } }
    _forms = [form]
  }
  public init(contentType: UTType, exporting: @escaping @Sendable (Item) async throws -> Data, importing: @escaping @Sendable (Data) async throws -> Item) { self.init(contentType, exporting, importing) }
  public init(exportedContentType: UTType, exporting: @escaping @Sendable (Item) async throws -> Data) { self.init(exportedContentType, exporting, nil) }
  public init(importedContentType: UTType, importing: @escaping @Sendable (Data) async throws -> Item) { self.init(importedContentType, nil, importing) }
}
public struct SentTransferredFile: Sendable {
  public let file: URL, allowAccessingOriginalFile: Bool
  public init(_ file: URL, allowAccessingOriginalFile: Bool = false) { (self.file, self.allowAccessingOriginalFile) = (file, allowAccessingOriginalFile) }
}
public struct ReceivedTransferredFile: Sendable { public let file: URL, isOriginalFile: Bool }
public struct FileRepresentation<Item: Transferable>: TransferRepresentation {
  public typealias Body = Never
  public let _forms: [_TransferForm<Item>]
  public var body: Never { fatalError("has no body") }
  private init(_ type: UTType, _ exporting: (@Sendable (Item) async throws -> SentTransferredFile)?, _ importing: (@Sendable (ReceivedTransferredFile) async throws -> Item)?) {
    var form = _TransferForm<Item>(type: type)
    if let exporting { form.export = { let sent = try await exporting($0); return .file(sent.file, isOriginal: sent.allowAccessingOriginalFile) } }
    if let importing {
      form.import = { content in
        switch content {
        case .file(let url, let isOriginal): return try await importing(ReceivedTransferredFile(file: url, isOriginalFile: isOriginal))
        case .data(let data):
          // The file is only there while the closure runs, so apps copy it, as on iOS.
          let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
          defer { try? FileManager.default.removeItem(at: folder) }
          try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
          let url = folder.appendingPathComponent("item" + (type.preferredFilenameExtension.map { "." + $0 } ?? ""))
          try data.write(to: url)
          return try await importing(ReceivedTransferredFile(file: url, isOriginalFile: false))
        }
      }
    }
    _forms = [form]
  }
  public init(contentType: UTType, shouldAttemptToOpenInPlace: Bool = false, exporting: @escaping @Sendable (Item) async throws -> SentTransferredFile, importing: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item) { self.init(contentType, exporting, importing) }
  public init(exportedContentType: UTType, shouldAllowToOpenInPlace: Bool = false, exporting: @escaping @Sendable (Item) async throws -> SentTransferredFile) { self.init(exportedContentType, exporting, nil) }
  public init(importedContentType: UTType, shouldAttemptToOpenInPlace: Bool = false, importing: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item) { self.init(importedContentType, nil, importing) }
}
/// JSON only: other encoders cannot be chosen yet.
public struct CodableRepresentation<Item: Transferable & Codable>: TransferRepresentation {
  public typealias Body = Never
  public let _forms: [_TransferForm<Item>]
  public var body: Never { fatalError("has no body") }
  public init(contentType: UTType) {
    _forms = [_TransferForm(type: contentType, export: { .data(try JSONEncoder().encode($0)) }, import: { try JSONDecoder().decode(Item.self, from: $0.data) })]
  }
  public init(for: Item.Type = Item.self, contentType: UTType) { self.init(contentType: contentType) }
  // Apple takes any encoder of Combine, which is not below this module here.
  public init(for: Item.Type = Item.self, contentType: UTType, encoder: JSONEncoder, decoder: JSONDecoder) {
    _forms = [_TransferForm(type: contentType, export: { .data(try encoder.encode($0)) }, import: { try decoder.decode(Item.self, from: $0.data) })]
  }
  public init(for: Item.Type = Item.self, contentType: UTType, encoder: PropertyListEncoder, decoder: PropertyListDecoder) {
    _forms = [_TransferForm(type: contentType, export: { .data(try encoder.encode($0)) }, import: { try decoder.decode(Item.self, from: $0.data) })]
  }
}
/// Uses the forms of another type.
public struct ProxyRepresentation<Item: Transferable, ProxyRepresentation: Transferable>: TransferRepresentation {
  public typealias Body = Never
  public let _forms: [_TransferForm<Item>]
  public var body: Never { fatalError("has no body") }
  private init(_ exporting: (@Sendable (Item) throws -> ProxyRepresentation)?, _ importing: (@Sendable (ProxyRepresentation) throws -> Item)?) {
    _forms = ProxyRepresentation._transferForms.map { form in
      var mine = _TransferForm<Item>(type: form.type)
      if let exporting, let write = form.export { mine.export = { try await write(exporting($0)) } }
      if let importing, let read = form.import { mine.import = { try importing(await read($0)) } }
      return mine
    }
  }
  public init(exporting: @escaping @Sendable (Item) throws -> ProxyRepresentation) { self.init(exporting, nil) }
  public init(importing: @escaping @Sendable (ProxyRepresentation) throws -> Item) { self.init(nil, importing) }
  public init(exporting: @escaping @Sendable (Item) throws -> ProxyRepresentation, importing: @escaping @Sendable (ProxyRepresentation) throws -> Item) { self.init(Optional(exporting), Optional(importing)) }
}
public struct _ChangedRepresentation<Item: Transferable>: TransferRepresentation {
  public typealias Body = Never
  public let _forms: [_TransferForm<Item>]
  public var body: Never { fatalError("has no body") }
}
public enum TransferRepresentationVisibility: Sendable { case all, team, group, ownProcess }
extension TransferRepresentation {
  private func changed(_ change: (inout _TransferForm<Item>) -> Void) -> _ChangedRepresentation<Item> {
    _ChangedRepresentation(_forms: _forms.map { var form = $0; change(&form); return form })
  }
  public func exportingCondition(_ condition: @escaping @Sendable (Item) -> Bool) -> some TransferRepresentation<Item> { changed { $0.condition = condition } }
  public func suggestedFileName(_ name: String) -> some TransferRepresentation<Item> { changed { $0.fileName = { _ in name } } }
  public func suggestedFileName(_ name: @escaping @Sendable (Item) -> String?) -> some TransferRepresentation<Item> { changed { $0.fileName = name } }
  /// Everything stays in this process anyway.
  public func visibility(_ visibility: TransferRepresentationVisibility) -> some TransferRepresentation<Item> { self }
}

extension Transferable {
  public static var _transferForms: [_TransferForm<Self>] {
    func forms<R: TransferRepresentation>(_ representation: R) -> [_TransferForm<Self>] { representation._forms as! [_TransferForm<Self>] }
    return forms(transferRepresentation)
  }
  public static func exportedContentTypes(visibility: TransferRepresentationVisibility = .all) -> [UTType] { _transferForms.filter { $0.export != nil }.map(\.type) }
  public static func importedContentTypes() -> [UTType] { _transferForms.filter { $0.import != nil }.map(\.type) }
  /// The forms that this value has, without those whose condition it fails.
  public func exportedContentTypes(_ visibility: TransferRepresentationVisibility = .all) -> [UTType] { Self._transferForms.filter { $0.export != nil && $0.condition(self) }.map(\.type) }
  public func importedContentTypes() -> [UTType] { Self.importedContentTypes() }
  public var suggestedFilename: String? { Self._transferForms.lazy.filter { $0.condition(self) }.compactMap { $0.fileName?(self) }.first }

  private func _exportForm(_ type: UTType?) throws -> _TransferForm<Self> {
    guard let form = Self._transferForms.first(where: { form in form.export != nil && type.map { form.type.conforms(to: $0) } ?? true && form.condition(self) }) else { throw TransferError.noForm("\(Self.self)") }
    return form
  }
  private static func _importForm(_ type: UTType?) throws -> _TransferForm<Self> {
    let known = _transferForms.filter { $0.import != nil }
    // A text file whose encoding isn't known is read as UTF-8.
    guard let form = known.first(where: { form in type.map { $0.conforms(to: form.type) } ?? true }) ?? (type == .plainText ? known.first { $0.type == .utf8PlainText } : nil) else { throw TransferError.noForm("\(Self.self)") }
    return form
  }
  public func exported(as contentType: UTType? = nil) async throws -> Data { try await _exportForm(contentType).export!(self).data }
  /// Writes a file into a folder and tells its place. A name that is taken gets a number.
  public func export(to directory: URL, contentType: UTType? = nil) async throws -> URL {
    let form = try _exportForm(contentType), content = try await form.export!(self)
    var name = form.fileName?(self) ?? suggestedFilename ?? "\(Self.self)"
    if case .file(let url, _) = content, form.fileName == nil { name = url.lastPathComponent }
    var ending = (name as NSString).pathExtension
    if ending.isEmpty { ending = form.type.preferredFilenameExtension ?? "" } else { name = (name as NSString).deletingPathExtension }
    func place(_ number: Int) -> URL { directory.appendingPathComponent(name + (number > 1 ? " \(number)" : "") + (ending.isEmpty ? "" : "." + ending)) }
    var number = 1
    // Written beside its place first, because choosing a name and taking it then is one short step under a lock.
    let draft = directory.appendingPathComponent("." + UUID().uuidString)
    switch content {
    case .data(let data): try data.write(to: draft)
    case .file(let url, _): try FileManager.default.copyItem(at: url, to: draft)
    }
    return try _takingName {
      while FileManager.default.fileExists(atPath: place(number).path) { number += 1 }
      do { try FileManager.default.moveItem(at: draft, to: place(number)) } catch { try? FileManager.default.removeItem(at: draft); throw error }
      return place(number)
    }
  }
  /// The file is only there while `fileHandler` runs.
  public func withExportedFile<Result>(contentType: UTType? = nil, fileHandler: (URL) async throws -> Result) async throws -> Result {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    return try await fileHandler(export(to: folder, contentType: contentType))
  }
  public init(importing data: Data, contentType: UTType?) async throws { self = try await Self._importForm(contentType).import!(.data(data)) }
  public init(importing file: URL, contentType: UTType?) async throws {
    let type = contentType ?? UTType(filenameExtension: file.pathExtension)
    self = try await Self._importForm(type).import!(.file(file, isOriginal: true))
  }
}

private let _namingLock = NSLock()
private func _takingName(_ take: () throws -> URL) rethrows -> URL {
  _namingLock.lock()
  defer { _namingLock.unlock() }
  return try take()
}

// MARK: Types that can be transferred by themselves

extension String: Transferable {
  public static var transferRepresentation: some TransferRepresentation {
    DataRepresentation<String>(contentType: .utf8PlainText, exporting: { Data($0.utf8) }, importing: {
      guard let text = String(data: $0, encoding: .utf8) else { throw TransferError.unreadable("text") }
      return text
    })
  }
}
extension Data: Transferable {
  public static var transferRepresentation: some TransferRepresentation { DataRepresentation<Data>(contentType: .data, exporting: { $0 }, importing: { $0 }) }
}
extension URL: Transferable {
  public static var transferRepresentation: some TransferRepresentation {
    DataRepresentation<URL>(contentType: .url, exporting: { $0.dataRepresentation }, importing: {
      guard let url = URL(dataRepresentation: $0, relativeTo: nil) else { throw TransferError.unreadable("link") }
      return url
    })
  }
}
extension AttributedString: Transferable {
  /// The text without its attributes.
  public static var transferRepresentation: some TransferRepresentation {
    ProxyRepresentation<AttributedString, String>(exporting: { String($0.characters) }, importing: { AttributedString($0) })
  }
}

// MARK: Item providers

extension NSItemProvider {
  public func register<T: Transferable>(_ transferable: @autoclosure @escaping @Sendable () -> T) {
    let item = transferable()
    for form in T._transferForms where form.condition(item) {
      guard let export = form.export else { continue }
      if suggestedName == nil, let name = form.fileName?(item) { suggestedName = name }
      registerItem(forTypeIdentifier: form.type.identifier) { done, _, _ in
        Task {
          do {
            switch try await export(item) {
            case .data(let data): done?(data, nil)
            case .file(let url, _): done?(url, nil)
            }
          } catch { done?(nil, error) }
        }
      }
    }
  }
  public func hasItem<T: Transferable>(for type: T.Type) -> Bool { _form(type) != nil }
  private func _form<T: Transferable>(_ type: T.Type) -> _TransferForm<T>? { T._transferForms.first { $0.import != nil && hasItemConformingToTypeIdentifier($0.type.identifier) } }
  @discardableResult
  public func loadTransferable<T: Transferable>(type: T.Type, completionHandler: @escaping @Sendable (Result<T, any Error>) -> Void) -> Progress {
    let progress = Progress(totalUnitCount: 1)
    guard let form = _form(type) else {
      DispatchQueue.global().async { completionHandler(.failure(TransferError.noForm("\(T.self)"))) }
      return progress
    }
    loadItem(forTypeIdentifier: form.type.identifier) { value, error in
      let content: _TransferContent? = switch value {
      case let data as Data: .data(data)
      case let url as URL: url.isFileURL && !form.type.conforms(to: .url) ? .file(url, isOriginal: false) : .data(url.dataRepresentation)
      case let text as String: .data(Data(text.utf8))
      default: nil
      }
      guard let content else { return completionHandler(.failure(error ?? TransferError.unreadable("\(T.self)"))) }
      Task {
        do { let item = try await form.import!(content); progress.completedUnitCount = 1; completionHandler(.success(item)) } catch { completionHandler(.failure(error)) }
      }
    }
    return progress
  }
}
