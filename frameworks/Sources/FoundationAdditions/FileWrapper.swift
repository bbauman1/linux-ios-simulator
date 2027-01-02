import Foundation

extension URL {
  /// Files outside the app's own folder need permission on iOS. Here every file is open to it.
  public func startAccessingSecurityScopedResource() -> Bool { true }
  public func stopAccessingSecurityScopedResource() {}
}

/// A file, a folder or a link, held in memory until it is written.
open class FileWrapper: NSObject, @unchecked Sendable {
  public struct ReadingOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let immediate = Self(rawValue: 1), withoutMapping = Self(rawValue: 2)
  }
  public struct WritingOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let atomic = Self(rawValue: 1), withNameUpdating = Self(rawValue: 2)
  }
  private enum Content { case file(Data), folder([String: FileWrapper]), link(URL) }
  private var content: Content
  open var filename: String?
  open var preferredFilename: String?
  open var fileAttributes: [String: Any] = [:]

  public init(regularFileWithContents contents: Data) { content = .file(contents) }
  public init(directoryWithFileWrappers children: [String: FileWrapper]) {
    content = .folder(children)
    for (name, child) in children where child.preferredFilename == nil { child.preferredFilename = name }
  }
  public init(symbolicLinkWithDestinationURL url: URL) { content = .link(url) }
  public init(url: URL, options: ReadingOptions = []) throws {
    let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
    switch attributes[.type] as? FileAttributeType {
    case .typeDirectory?:
      var children: [String: FileWrapper] = [:]
      for name in try FileManager.default.contentsOfDirectory(atPath: url.path) { children[name] = try FileWrapper(url: url.appendingPathComponent(name), options: options) }
      content = .folder(children)
    case .typeSymbolicLink?: content = .link(URL(fileURLWithPath: try FileManager.default.destinationOfSymbolicLink(atPath: url.path)))
    default: content = .file(try Data(contentsOf: url))
    }
    filename = url.lastPathComponent
    preferredFilename = filename
    for (key, value) in attributes { fileAttributes[key.rawValue] = value }
  }

  open var isDirectory: Bool { if case .folder = content { return true }; return false }
  open var isRegularFile: Bool { if case .file = content { return true }; return false }
  open var isSymbolicLink: Bool { if case .link = content { return true }; return false }
  open var regularFileContents: Data? { if case .file(let data) = content { return data }; return nil }
  open var fileWrappers: [String: FileWrapper]? { if case .folder(let children) = content { return children }; return nil }
  open var symbolicLinkDestinationURL: URL? { if case .link(let url) = content { return url }; return nil }

  /// Returns the name that the child got, which differs from its preferred one if that is taken.
  @discardableResult open func addFileWrapper(_ child: FileWrapper) -> String {
    guard case .folder(var children) = content else { preconditionFailure("Only a folder can hold other files") }
    let wanted = child.preferredFilename ?? child.filename ?? "Untitled"
    var name = wanted, count = 1
    while children[name] != nil { count += 1; name = "\(count)__#$!@%!#__\(wanted)" }
    children[name] = child
    child.filename = name
    content = .folder(children)
    return name
  }
  @discardableResult open func addRegularFile(withContents data: Data, preferredFilename: String) -> String {
    let child = FileWrapper(regularFileWithContents: data)
    child.preferredFilename = preferredFilename
    return addFileWrapper(child)
  }
  open func removeFileWrapper(_ child: FileWrapper) {
    guard case .folder(let children) = content else { return }
    content = .folder(children.filter { $0.value !== child })
  }
  open func keyForChildFileWrapper(_ child: FileWrapper) -> String? { fileWrappers?.first { $0.value === child }?.key }

  open func write(to url: URL, options: WritingOptions = [], originalContentsURL: URL? = nil) throws {
    switch content {
    case .file(let data): try data.write(to: url, options: options.contains(.atomic) ? .atomic : [])
    case .link(let target): try FileManager.default.createSymbolicLink(at: url, withDestinationURL: target)
    case .folder(let children):
      try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
      for (name, child) in children { try child.write(to: url.appendingPathComponent(name), options: options) }
    }
    if options.contains(.withNameUpdating) { filename = url.lastPathComponent }
  }
  open func read(from url: URL, options: ReadingOptions = []) throws {
    let new = try FileWrapper(url: url, options: options)
    (content, filename, fileAttributes) = (new.content, new.filename, new.fileAttributes)
  }
}
