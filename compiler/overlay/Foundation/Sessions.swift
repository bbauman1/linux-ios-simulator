// Initializers and settings that GNUstep has in another form.
import Dispatch

extension Process {
  public var currentDirectoryURL: URL? {
    get { URL(fileURLWithPath: currentDirectoryPath) }
    set { currentDirectoryPath = newValue?.path ?? FileManager.default.currentDirectoryPath }
  }
}
extension NSCompoundPredicate {
  public convenience init(andPredicateWithSubpredicates parts: [NSPredicate]) { self.init(type: .and, subpredicates: parts) }
  public convenience init(orPredicateWithSubpredicates parts: [NSPredicate]) { self.init(type: .or, subpredicates: parts) }
  public convenience init(notPredicateWithSubpredicate part: NSPredicate) { self.init(type: .not, subpredicates: [part]) }
}

extension NSError { public typealias UserInfoKey = NSString }

/// What an undo step calls
private final class UndoStep: NSObject {
  let run: (AnyObject) -> Void
  weak var target: AnyObject?
  init(_ target: AnyObject, _ run: @escaping (AnyObject) -> Void) { self.target = target; self.run = run }
}
/// The one object that the undo manager takes for a target which isn't an NSObject
private final class UndoStandIn: NSObject {
  private static let key = UnsafeRawPointer(UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1))
  static func of(_ target: AnyObject) -> NSObject {
    if let one = objc_getAssociatedObject(target, key) as? UndoStandIn { return one }
    let one = UndoStandIn(); objc_setAssociatedObject(target, key, one, .OBJC_ASSOCIATION_RETAIN); return one
  }
}
extension NSObject {
  @objc(_simUndo:) fileprivate func _simUndo(_ step: UndoStep) { if let target = step.target { step.run(target) } }
}
extension UndoManager {
  @preconcurrency public func registerUndo<Target: AnyObject>(withTarget target: Target, handler: @escaping @MainActor @Sendable (Target) -> Void) {
    let step = UndoStep(target) { target in
      let run = unsafeBitCast(handler, to: ((Target) -> Void).self)
      run(unsafeDowncast(target, to: Target.self))
    }
    registerUndo(withTarget: target as? NSObject ?? UndoStandIn.of(target), selector: #selector(NSObject._simUndo(_:)), object: step)
  }
  /// The same as GNUstep's, which only knows the objects that stand in for targets like these.
  public func removeAllActions<Target: AnyObject>(withTarget target: Target) { __removeAllActions(withTarget: target as? NSObject ?? UndoStandIn.of(target)) }
}

extension DispatchSource {
  /// Nothing sets this off by itself. `SimulatorMemoryPressure` posted to the default notification center does, with the event
  /// (1, 2 or 4) as an Int in the user info under "event".
  public class func makeMemoryPressureSource(eventMask: MemoryPressureEvent, queue: DispatchQueue? = nil) -> DispatchSourceMemoryPressure {
    let source = DispatchSource.makeUserDataOrSource(queue: queue) as! DispatchSource
    let link = PressureLink(source, eventMask)
    link.observer = NotificationCenter.default.addObserver(forName: .init("SimulatorMemoryPressure"), object: nil, queue: nil) { note in
      guard let source = link.source else { return link.stop() }
      let event = (note.userInfo?["event"] as? Int).map(UInt.init(bitPattern:)) ?? 2
      if link.mask.contains(MemoryPressureEvent(rawValue: event)), !(source as DispatchSourceProtocol).isCancelled { (source as DispatchSourceUserDataOr).or(data: event) }
    }
    return source as DispatchSourceMemoryPressure
  }
}
private final class PressureLink: @unchecked Sendable {
  weak var source: DispatchSource?
  let mask: DispatchSource.MemoryPressureEvent
  var observer: (any NSObjectProtocol)?
  init(_ source: DispatchSource, _ mask: DispatchSource.MemoryPressureEvent) { self.source = source; self.mask = mask }
  func stop() { if let observer { NotificationCenter.default.removeObserver(observer) }; observer = nil }
}

extension ProgressKind { public static let file = ProgressKind(rawValue: "NSProgressKindFile") }
extension Progress.FileOperationKind {
  public static let downloading = Self(rawValue: "NSProgressFileOperationKindDownloading"), copying = Self(rawValue: "NSProgressFileOperationKindCopying")
  public static let receiving = Self(rawValue: "NSProgressFileOperationKindReceiving"), decompressingAfterDownloading = Self(rawValue: "NSProgressFileOperationKindDecompressingAfterDownloading")
}

extension NSExpression {
  public convenience init(format: String, _ arguments: any CVarArg...) { self.init(format: format, argumentArray: arguments) }
}

extension UserDefaults {
  /// As on Apple's systems, a file is kept as its path and any other address as an archive.
  public func set(_ url: URL?, forKey key: String) {
    guard let url else { return removeObject(forKey: key) }
    if url.isFileURL { return set((url.path as NSString).abbreviatingWithTildeInPath, forKey: key) }
    set(try? NSKeyedArchiver.archivedData(withRootObject: url as NSURL, requiringSecureCoding: true), forKey: key)
  }
  public func url(forKey key: String) -> URL? {
    switch object(forKey: key) {
    case let path as String: URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
    case let data as Data: (try? NSKeyedUnarchiver.unarchivedObject(ofClass: NSURL.self, from: data)) as URL?
    default: nil
    }
  }
}

/// Something that says how far along it is.
@objc public protocol ProgressReporting: NSObjectProtocol { var progress: Progress { get } }
extension JSONSerialization.ReadingOptions { public static var fragmentsAllowed: Self { .allowFragments } }

extension URLSessionTask {
  public static let defaultPriority: Float = 0.5, lowPriority: Float = 0.25, highPriority: Float = 0.75
}
