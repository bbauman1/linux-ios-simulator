// Names of TabularData that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("TabularData: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("TabularData: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension DataFrame {
}
extension GroupSummaries {
  public func description(options: FormattingOptions) -> String { "" }
}
public struct ShapedData: @unchecked Sendable {
  public var shape: [Int] = []
  public var strides: [Int] = []
  init() {}
}
extension ColumnProtocol {
  public var name: String { "" }
}
extension AnyColumnProtocol {
  public var name: String { "" }
}
extension AnyColumnPrototype {
  public var name: String { "" }
}
