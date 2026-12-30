// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import Foundation
import FoundationAdditions

extension Column {
  public var missingCount: Int { 0 }
}
extension ColumnSlice {
  public var missingCount: Int { 0 }
}
extension DiscontiguousColumnSlice {
  public var missingCount: Int { 0 }
}
extension AnyColumnSlice {
}
