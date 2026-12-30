// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import Foundation
import FoundationAdditions

extension Column {
  public var missingCount: Int { 0 }
}
extension ColumnSlice {
  public var count: Int { 0 }
  public var missingCount: Int { 0 }
  public var customMirror: Mirror { _missing() }
}
extension DiscontiguousColumnSlice {
  public var missingCount: Int { 0 }
  public var customMirror: Mirror { _missing() }
}
extension AnyColumnSlice {
  public var customMirror: Mirror { _missing() }
}
