import Foundation
import FoundationAdditions
import UniformTypeIdentifiers

/// Names a medication or another thing of a health record.
open class HKHealthConceptIdentifier: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
  public let domain: HKHealthConceptDomain
  let id: String
  init(_ domain: HKHealthConceptDomain = .medication, _ id: String = UUID().uuidString) { self.domain = domain; self.id = id }
  public static var supportsSecureCoding: Bool { true }
  public required init?(coder: NSCoder) {
    guard let domain = coder.decodeObject(of: NSString.self, forKey: "domain"), let id = coder.decodeObject(of: NSString.self, forKey: "id") else { return nil }
    self.domain = .init(rawValue: domain as String); self.id = id as String
  }
  open func encode(with coder: NSCoder) { coder.encode(domain.rawValue as NSString, forKey: "domain"); coder.encode(id as NSString, forKey: "id") }
  open func copy(with zone: NSZone? = nil) -> Any { self }
  open override func isEqual(_ object: Any?) -> Bool { (object as? HKHealthConceptIdentifier).map { $0.domain == domain && $0.id == id } ?? false }
  open override var hash: Int { id.hashValue }
}

/// A file that belongs to a sample
open class HKAttachment: NSObject, @unchecked Sendable {
  public let identifier: UUID, name: String, contentType: UTType, size: Int, creationDate: Date, metadata: [String: Any]?
  init(_ one: Attached.Entry) {
    identifier = one.id; name = one.name; contentType = UTType(one.type) ?? .data; size = one.size; creationDate = one.date
    metadata = one.metadata.flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) as? [String: Any] }
  }
  open override func isEqual(_ object: Any?) -> Bool { (object as? HKAttachment)?.identifier == identifier }
  open override var hash: Int { identifier.hashValue }

  public struct AsyncBytes: AsyncSequence, Sendable {
    public typealias Element = UInt8
    fileprivate let read: @Sendable () throws -> Data
    public struct AsyncIterator: AsyncIteratorProtocol {
      fileprivate let read: @Sendable () throws -> Data; fileprivate var rest: Data.Iterator?
      public mutating func next() async throws -> UInt8? { if rest == nil { rest = try read().makeIterator() }; return rest!.next() }
    }
    public func makeAsyncIterator() -> AsyncIterator { .init(read: read) }
  }
}

/// The files, in Library/Health/Attachments of the app's own folder
final class Attached: @unchecked Sendable {
  struct Entry: Codable { var id: UUID, owner: UUID, name: String, type: String, size: Int, date: Date, metadata: Data? }
  static let shared = Attached()
  private let lock = NSLock(), folder = URL.libraryDirectory.appending(path: "Health/Attachments")
  private var all: [Entry]
  private init() { all = (try? JSONDecoder().decode([Entry].self, from: Data(contentsOf: folder.appending(path: "list.json")))) ?? [] }
  private func write() throws { try JSONEncoder().encode(all).write(to: folder.appending(path: "list.json"), options: .atomic) }
  func add(_ owner: UUID, _ name: String, _ type: UTType, _ url: URL, _ metadata: [String: Any]?) throws -> HKAttachment {
    let data = try Data(contentsOf: url), new = Entry(id: UUID(), owner: owner, name: name, type: type.identifier, size: data.count, date: Date(), metadata: try metadata.map { try PropertyListSerialization.data(fromPropertyList: $0, format: .binary, options: 0) })
    try lock.withLock { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); try data.write(to: folder.appending(path: new.id.uuidString)); all.append(new); try write() }
    return HKAttachment(new)
  }
  func of(_ owner: UUID) -> [HKAttachment] { lock.withLock { all.filter { $0.owner == owner }.map(HKAttachment.init) } }
  func remove(_ id: UUID, from owner: UUID) throws {
    try lock.withLock {
      guard let at = all.firstIndex(where: { $0.id == id && $0.owner == owner }) else { throw HKError(.errorInvalidArgument) }
      all.remove(at: at); try? FileManager.default.removeItem(at: folder.appending(path: id.uuidString)); try write()
    }
  }
  func read(_ id: UUID) throws -> Data { do { return try Data(contentsOf: folder.appending(path: id.uuidString)) } catch { throw HKError(.errorNoData) } }
}

open class HKAttachmentStore: NSObject, @unchecked Sendable {
  public init(healthStore: HKHealthStore) {}
  private func answer<T>(_ completion: @escaping @Sendable (T?, (any Error)?) -> Void, _ body: @escaping () throws -> T) {
    nonisolated(unsafe) let completion = completion, body = body; Database.shared.queue.async { do { completion(try body(), nil) } catch { completion(nil, error) } }
  }
  @preconcurrency open func addAttachment(to object: HKObject, name: String, contentType: UTType, url: URL, metadata: [String: Any]? = nil, completion: @escaping @Sendable (HKAttachment?, (any Error)?) -> Void) { answer(completion) { try Attached.shared.add(object.uuid, name, contentType, url, metadata) } }
  open func addAttachment(to object: HKObject, name: String, contentType: UTType, url: URL, metadata: [String: Any]? = nil) async throws -> HKAttachment { try Attached.shared.add(object.uuid, name, contentType, url, metadata) }
  @preconcurrency open func getAttachments(for object: HKObject, completion: @escaping @Sendable ([HKAttachment]?, (any Error)?) -> Void) { answer(completion) { Attached.shared.of(object.uuid) } }
  open func attachments(for object: HKObject) async throws -> [HKAttachment] { Attached.shared.of(object.uuid) }
  open func getAttachments(for object: HKObject) async throws -> [HKAttachment] { Attached.shared.of(object.uuid) }
  @preconcurrency open func removeAttachment(_ attachment: HKAttachment, from object: HKObject, completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { answer({ completion($0 ?? false, $1) }) { try Attached.shared.remove(attachment.identifier, from: object.uuid); return true } }
  open func removeAttachment(_ attachment: HKAttachment, from object: HKObject) async throws { try Attached.shared.remove(attachment.identifier, from: object.uuid) }
  open func dataReader(for attachment: HKAttachment) -> HKAttachmentDataReader { HKAttachmentDataReader(attachment) }
  @preconcurrency @discardableResult open func getData(for attachment: HKAttachment, completion: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress {
    let progress = Progress(totalUnitCount: Int64(attachment.size)); answer(completion) { defer { progress.completedUnitCount = progress.totalUnitCount }; return try Attached.shared.read(attachment.identifier) }; return progress
  }
  /// Gives the file in pieces, and says with the last one that it is the last.
  @preconcurrency @discardableResult open func streamData(for attachment: HKAttachment, dataHandler: @escaping @Sendable (Data?, (any Error)?, Bool) -> Void) -> Progress {
    let progress = Progress(totalUnitCount: Int64(attachment.size)); nonisolated(unsafe) let dataHandler = dataHandler
    Database.shared.queue.async {
      do {
        let all = try Attached.shared.read(attachment.identifier); var at = 0
        repeat { let end = min(at + 65536, all.count); progress.completedUnitCount = Int64(end); dataHandler(Data(all[at..<end]), nil, end == all.count); at = end } while at < all.count
      } catch { dataHandler(nil, error, true) }
    }
    return progress
  }
}
open class HKAttachmentDataReader: NSObject, @unchecked Sendable {
  public let attachment: HKAttachment, progress: Progress
  init(_ attachment: HKAttachment) { self.attachment = attachment; progress = Progress(totalUnitCount: Int64(attachment.size)) }
  open var data: Data { get async throws { let all = try Attached.shared.read(attachment.identifier); progress.completedUnitCount = progress.totalUnitCount; return all } }
  open var bytes: HKAttachment.AsyncBytes { let id = attachment.identifier; return .init { try Attached.shared.read(id) } }
}
